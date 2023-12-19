// SPDX-License-Identifier: MIT
pragma solidity ^0.8.9;

import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "@openzeppelin/contracts-upgradeable/security/ReentrancyGuardUpgradeable.sol";
import "@openzeppelin/contracts-upgradeable/access/OwnableUpgradeable.sol";
import "@openzeppelin/contracts-upgradeable/proxy/utils/Initializable.sol";
import "hardhat/console.sol";

import "./interfaces/IOrderBook.sol";
import "./interfaces/IEnergyVault.sol";
import "./interfaces/ITRGYVault.sol";
import "./libraries/WadRayMath.sol";

contract OrderBook is
    Initializable,
    IOrderBook,
    ReentrancyGuardUpgradeable,
    OwnableUpgradeable
{
    bool public paused;
    address public energyVault;
    address public TRGY;

    uint256 public sellOrderCount;
    uint256 public buyOrderCount;
    uint256 public transactionCount;
    uint256 public fee;
    address public treasury;
    uint256 public spread;
    uint256 public partFillBuyOrderCount;
    uint256 lastID;

    struct BuyOrder {
        uint256 energyAmount;
        address recipientMeter;
        uint256 price;
        address buyer;
        string timestamp;
        bool partFill;
        uint256 pricePerKW;
    }
    BuyOrder[] public buyOrders;
    BuyOrder[] public partfillBuyOrders;

    struct SellOrder {
        uint256 energyAmount;
        uint256 price;
        address seller;
        string timestamp;
        bool available;
        uint256 pricePerKW;
    }
    SellOrder[] public sellOrders;
    SellOrder[] public sellOrdersToPartFill;

    struct Transaction {
        uint256 id;
        uint256 energyAmount;
        uint256 price;
        address seller;
        address buyer;
        address recipientMeter;
        string maker;
        uint256 timestamp;
        string status;
    }
    Transaction[] public transactions;

    // Events
    event Buy(
        address indexed _user,
        uint256 price,
        uint256 energy,
        address indexed recipientMeter,
        bool partFill,
        uint256 index
    );

    event Sell(
        address indexed _user,
        uint256 price,
        uint256 energy,
        uint256 index
    );

    event Trade(
        uint256 id,
        address indexed seller,
        address indexed buyer,
        uint256 price,
        uint256 energy,
        address indexed recipientMeter,
        uint256 index
    );

    event TradeConfimed(
        uint256 id,
        address indexed seller,
        address indexed buyer,
        uint256 price,
        uint256 energy,
        address indexed recipientMeter
    );

    // Updated State
    uint256 public sellOrdersToPartFillCount;
    SellOrder[] resetSellArray;
    BuyOrder[] resetBuyArray;
    Transaction[] resetTransactionArray;
    address public TRGVault;
    Transaction public filteredTransaction;
    Transaction[] public transactionLogs;
    uint256 public transactionLogsCount;
    Transaction[] resetTransactionLogsArray;

    // Initialize
    function init(address _energyVault, address _TRGY) external initializer {
        energyVault = _energyVault;
        TRGY = _TRGY;
        paused = false;
        __Ownable_init();
    }

    // Modifiers
    modifier isPaused() {
        require(!paused, "All activities have been haulted");
        _;
    }
    modifier checkFee(uint256 _price) {
        require(_price > fee, "All activities have been haulted");
        _;
    }

    function createSellOrder(
        uint256 _energyAmount,
        uint256 _price,
        string memory _timestamp,
        uint256 _pricePerKW
    ) external nonReentrant checkFee(_price) isPaused {
        sellOrders.push(
            SellOrder(
                _energyAmount,
                _price,
                msg.sender,
                _timestamp,
                true,
                _pricePerKW
            )
        );
        IEnergyVault(energyVault).addWATTPool(_energyAmount, msg.sender);
        IEnergyVault(energyVault).deductWATTUserBalance(
            msg.sender,
            _energyAmount
        );
        emit Sell(msg.sender, _price, _energyAmount, sellOrders.length - 1);
        sellOrderCount = sellOrders.length;
    }

    function cancelSellOrder(uint256 index) external nonReentrant isPaused {
        require(index < sellOrders.length, "Invalid index");
        require(index >= 0, "Invalid index");
        // Shift elements to the left starting from the index to be removed
        for (uint256 i = index; i < sellOrders.length - 1; i++) {
            sellOrders[i] = sellOrders[i + 1];
        }
        IEnergyVault(energyVault).addWATTUserBalance(
            msg.sender,
            sellOrders[sellOrders.length - 1].energyAmount
        );
        IEnergyVault(energyVault).deductWATTPool(
            sellOrders[sellOrders.length - 1].energyAmount,
            msg.sender
        );

        // Remove the last element
        sellOrders.pop();
        sellOrderCount -= 1;
    }

    function createBuyOrder(
        uint256 _energyAmount,
        uint256 _price,
        string memory _timestamp,
        address _recipientMeter,
        bool _partfill,
        uint256 _pricePerKW
    ) external nonReentrant checkFee(_price) isPaused {
        uint256 _fee = fee;
        uint256 price;
        if (_partfill == true) {
            _fee = fee * 5;
            price = _price - _fee;
        } else {
            price = _price - fee;
        }

        // Deduct the fee
        bool deductFee = IERC20(TRGY).transferFrom(msg.sender, treasury, _fee);
        if (!deductFee) revert();

        // transfer TRGY to the Vault
        bool buySuccess = IERC20(TRGY).transferFrom(
            msg.sender,
            energyVault,
            price
        );
        if (!buySuccess) revert();

        IEnergyVault(energyVault).addTRGYPool(price, msg.sender);
        if (_partfill == true) {
            partfillBuyOrders.push(
                BuyOrder(
                    _energyAmount,
                    _recipientMeter,
                    price,
                    msg.sender,
                    _timestamp,
                    _partfill,
                    _pricePerKW
                )
            );
            partFillBuyOrderCount = partfillBuyOrders.length;
        } else {
            buyOrders.push(
                BuyOrder(
                    _energyAmount,
                    _recipientMeter,
                    price,
                    msg.sender,
                    _timestamp,
                    _partfill,
                    _pricePerKW
                )
            );
            buyOrderCount = buyOrders.length;
        }
        emit Buy(
            msg.sender,
            price,
            _energyAmount,
            _recipientMeter,
            _partfill,
            buyOrders.length - 1
        );
    }

    function cancelBuyOrder(
        uint256 index,
        bool partFill
    ) external nonReentrant isPaused {
        require(index < buyOrders.length, "Invalid index");
        require(index >= 0, "Invalid index");
        // Shift elements to the left starting from the index to be removed
        if (partFill == true) {
            for (uint256 i = index; i < partfillBuyOrders.length - 1; i++) {
                partfillBuyOrders[i] = partfillBuyOrders[i + 1];
            }
            // Withdraw from Vault
            IEnergyVault(energyVault).withdrawTRGY(
                msg.sender,
                msg.sender,
                partfillBuyOrders[partfillBuyOrders.length - 1].price
            );
            // Deduct from the pool
            IEnergyVault(energyVault).deductTRGYPool(
                partfillBuyOrders[partfillBuyOrders.length - 1].price,
                msg.sender
            );

            // Remove the last element
            partfillBuyOrders.pop();
            partFillBuyOrderCount -= 1;
        } else {
            for (uint256 i = index; i < buyOrders.length - 1; i++) {
                buyOrders[i] = buyOrders[i + 1];
            }
            // Withdraw from Vault
            IEnergyVault(energyVault).withdrawTRGY(
                msg.sender,
                msg.sender,
                buyOrders[buyOrders.length - 1].price
            );
            // Deduct from the pool
            IEnergyVault(energyVault).deductTRGYPool(
                buyOrders[buyOrders.length - 1].price,
                msg.sender
            );

            // Remove the last element
            buyOrders.pop();
            buyOrderCount -= 1;
        }
    }

    // Match orders
    function matchOrder(string calldata maker) public nonReentrant isPaused {
        uint priceDiff;
        for (uint256 i = 0; i < buyOrders.length; i++) {
            for (uint256 j = 0; j < sellOrders.length; j++) {
                if (sellOrders[j].available == true) {
                    if (sellOrders[j].pricePerKW >= buyOrders[i].pricePerKW) {
                        priceDiff =
                            sellOrders[j].pricePerKW -
                            buyOrders[i].pricePerKW;
                    } else {
                        priceDiff =
                            buyOrders[i].pricePerKW -
                            sellOrders[j].pricePerKW;
                    }

                    if (
                        sellOrders[j].energyAmount ==
                        buyOrders[i].energyAmount &&
                        priceDiff <= spread
                    ) {
                        lastID += 1;
                        transactions.push(
                            Transaction(
                                lastID,
                                sellOrders[j].energyAmount,
                                buyOrders[i].price - fee,
                                sellOrders[j].seller,
                                buyOrders[i].buyer,
                                buyOrders[i].recipientMeter,
                                maker,
                                block.timestamp,
                                "pending"
                            )
                        );

                        transactionLogs.push(
                             Transaction(
                                lastID,
                                sellOrders[j].energyAmount,
                                buyOrders[i].price - fee,
                                sellOrders[j].seller,
                                buyOrders[i].buyer,
                                buyOrders[i].recipientMeter,
                                maker,
                                block.timestamp,
                                "pending"
                            )
                        );
                        
                        transactionLogsCount = transactionLogs.length;

                        // Deduct fee
                        IEnergyVault(energyVault).withdrawTRGY(
                            buyOrders[i].buyer,
                            treasury,
                            fee
                        );
                        transactionCount = transactions.length;
                        // Destroy orders
                        // Shift elements to the left starting from the index to be removed
                        for (uint256 s = j; s < sellOrders.length - 1; s++) {
                            sellOrders[s] = sellOrders[s + 1];
                        }

                        for (uint256 b = i; b < buyOrders.length - 1; b++) {
                            buyOrders[b] = buyOrders[b + 1];
                        }

                        emit Trade(
                            lastID,
                            sellOrders[sellOrders.length - 1].seller,
                            buyOrders[buyOrders.length - 1].buyer,
                            buyOrders[buyOrders.length - 1].price - fee,
                            sellOrders[sellOrders.length - 1].energyAmount,
                            buyOrders[buyOrders.length - 1].recipientMeter,
                            transactions.length - 1
                        );
                        // Remove the last element
                        sellOrders.pop();
                        buyOrders.pop();
                        buyOrderCount -= 1;
                        sellOrderCount -= 1;
                    }
                }
            }
        }
    }

    function fillOrder(
        uint256 energyAmount,
        uint256 price,
        address seller,
        address buyer,
        address recipientMeter,
        string memory maker,
        uint256 buyIndex,
        uint256 sellIndex
    ) external nonReentrant isPaused {
        lastID += 1;
        uint256 actualPrice = price - fee;
        transactions.push(
            Transaction(
                lastID,
                energyAmount,
                actualPrice,
                seller,
                buyer,
                recipientMeter,
                maker,
                block.timestamp,
                "pending"
            )
        );

        // update partFillBuyOrder
        partfillBuyOrders[buyIndex].energyAmount -= energyAmount;
        if (partfillBuyOrders[buyIndex].price < price) {
            partfillBuyOrders[buyIndex].price = 0;
        } else {
            partfillBuyOrders[buyIndex].price -= price;
        }

        // update sell order
        sellOrders[sellIndex].energyAmount -= energyAmount;
        if (partfillBuyOrders[buyIndex].price < price) {
            sellOrders[sellIndex].price = 0;
        } else {
            sellOrders[sellIndex].price -= price;
        }

        // Deduct fee
        IEnergyVault(energyVault).withdrawTRGY(buyer, treasury, fee);
        transactionCount = transactions.length;
        emit Trade(
            lastID,
            seller,
            buyer,
            actualPrice,
            energyAmount,
            recipientMeter,
            transactions.length - 1
        );
        deletePartFillBuyOrders();
    }

    function deletePartFillBuyOrders() internal {
        for (uint256 i = 0; i < partfillBuyOrders.length; i++) {
            if (partfillBuyOrders[i].energyAmount == 0) {
                deletePartFillBuyOder(i);
            }
        }
    }

    function deletePartFillBuyOder(uint256 index) internal {
        require(index < partfillBuyOrders.length, "Invalid index");
        require(index >= 0, "Invalid index");
        // Shift elements to the left starting from the index to be removed
        for (uint256 i = index; i < partfillBuyOrders.length - 1; i++) {
            partfillBuyOrders[i] = partfillBuyOrders[i + 1];
        }
        // Remove the last element
        partfillBuyOrders.pop();
        partFillBuyOrderCount -= 1;
    }

    function getSellOrdersToPartFill(
        uint256 _energyAmount
    ) external nonReentrant isPaused {
        uint256 totalEnergyAmount;
        for (uint256 i = 0; i < sellOrders.length; i++) {
            if (sellOrders[i].available == true) {
                if (sellOrders[i].energyAmount >= _energyAmount) {
                    sellOrdersToPartFill.push(sellOrders[i]);
                    totalEnergyAmount += sellOrders[i].energyAmount;
                    sellOrders[i].available = false;
                    sellOrdersToPartFillCount += 1;
                    break;
                }
                if (sellOrders[i].energyAmount < _energyAmount) {
                    totalEnergyAmount += sellOrders[i].energyAmount;
                    sellOrdersToPartFill.push(sellOrders[i]);
                    sellOrders[i].available = false;
                    sellOrdersToPartFillCount += 1;
                    if (totalEnergyAmount >= _energyAmount) {
                        break;
                    }
                }
            }
        }
    }

    function returnSellOrders() external nonReentrant isPaused {
        // Return remaining sell orders to array
        for (uint256 i = 0; i < sellOrders.length; i++) {
            if (
                sellOrders[i].energyAmount != 0 &&
                sellOrders[i].available == false
            ) {
                sellOrders[i].available = true;
            }
            if (sellOrders[i].energyAmount == 0) {
                deleteSellOrder(i);
            }
        }
        sellOrdersToPartFill = resetSellArray;
        sellOrdersToPartFillCount = sellOrdersToPartFill.length;
    }

    function deleteSellOrder(uint256 index) internal {
        require(index < sellOrders.length, "Invalid index");
        require(index >= 0, "Invalid index");
        // Shift elements to the left starting from the index to be removed
        for (uint256 i = index; i < sellOrders.length - 1; i++) {
            sellOrders[i] = sellOrders[i + 1];
        }
        // Remove the last element
        sellOrders.pop();
        sellOrderCount -= 1;
    }

    function confirmTransaction(
        uint256 transactionId
    ) external nonReentrant isPaused {
        // Filter out transaction
        uint256 transactionIndex;
        uint256 money = 0;
        for (uint256 i = 0; i < transactions.length; i++) {
            if (transactions[i].id == transactionId) {
                filteredTransaction = transactions[i];
                transactionIndex = i;
                break;
            }
        }

        if (filteredTransaction.price > fee) {
            money = filteredTransaction.price - fee;
        }

        // Withdraw from Vault
        IEnergyVault(energyVault).withdrawTRGY(
            filteredTransaction.buyer,
            filteredTransaction.seller,
            money
        );

        IEnergyVault(energyVault).addWATTUserBalance(
            msg.sender,
            filteredTransaction.energyAmount
        );

        // Deduct from the pool
        IEnergyVault(energyVault).deductWATTPool(
            filteredTransaction.energyAmount,
            msg.sender
        );
        IEnergyVault(energyVault).deductTRGYPool(
            money,
            filteredTransaction.buyer
        );

        // Increase trading Volume
        ITRGYVault(TRGVault).increaseTRGYTradingVol(money);

        IEnergyVault(energyVault).increaseWATTTradingVolume(
            filteredTransaction.energyAmount
        );

        // Delete transaction
        // Shift elements to the left starting from the index
        for (uint256 i = transactionIndex; i < transactions.length - 1; i++) {
            transactions[i] = transactions[i + 1];
        }

        // Reduce the length of the array by 1
        transactions.pop();
        transactionCount = transactions.length;

        emit TradeConfimed(
            filteredTransaction.id,
            filteredTransaction.seller,
            filteredTransaction.buyer,
            money,
            filteredTransaction.energyAmount,
            filteredTransaction.recipientMeter
        );
    }

    function setTreasury(address _treasury) external onlyOwner isPaused {
        require(_treasury != address(0), "address cannot be a zero address");
        treasury = _treasury;
    }

    function setTRGVault(address trgVault) external onlyOwner isPaused {
        require(trgVault != address(0), "address cannot be a zero address");
        TRGVault = trgVault;
    }

    function setSpread(uint256 _spread) external onlyOwner isPaused {
        spread = _spread;
    }

    function setFee(uint256 _fee) external onlyOwner isPaused {
        fee = _fee;
    }

    function pauseBook() external nonReentrant onlyOwner {
        paused = true;
    }

    function unPauseBook() external nonReentrant onlyOwner {
        paused = false;
    }

    function resetState() external nonReentrant onlyOwner {
        sellOrders = resetSellArray;
        buyOrders = resetBuyArray;
        transactions = resetTransactionArray;
        partfillBuyOrders = resetBuyArray;
        transactionLogs = resetTransactionLogsArray;
        partFillBuyOrderCount = 0;
        transactionCount = 0;
        transactionLogsCount = 0;
        buyOrderCount = 0;
        sellOrderCount = 0;
    }
}

// SPDX-License-Identifier: MIT
pragma solidity ^0.8.9;

import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "@openzeppelin/contracts-upgradeable/security/ReentrancyGuardUpgradeable.sol";
import "@openzeppelin/contracts-upgradeable/access/OwnableUpgradeable.sol";
import "@openzeppelin/contracts-upgradeable/proxy/utils/Initializable.sol";

import "./interfaces/IOrderBook.sol";
import "./interfaces/IEnergyVault.sol";
import "./interfaces/ITRGYVault.sol";
import "./libraries/UUID.sol";

contract OrderBook is
    Initializable,
    IOrderBook,
    ReentrancyGuardUpgradeable,
    UUID,
    OwnableUpgradeable
{
    bool public paused;
    address public energyVault;
    address public TRGY;

    struct BuyOrder {
        uint256 energyAmount;
        address recipientMeter;
        uint256 price;
        address buyer;
        string timestamp;
        bool partFill;
    }
    BuyOrder[] public buyOrders;
    BuyOrder[] partfillBuyOrders;

    struct SellOrder {
        uint256 energyAmount;
        uint256 price;
        address seller;
        string timestamp;
    }
    SellOrder[] public sellOrders;

    struct Transaction {
        string id;
        uint256 energyAmount;
        uint256 price;
        address seller;
        address buyer;
        address recipientMeter;
        string maker;
        string timestamp;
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
        string id,
        address indexed seller,
        address indexed buyer,
        uint256 price,
        uint256 energy,
        address indexed recipientMeter,
        uint256 index
    );

    event TradeConfimed(
        string id,
        address indexed seller,
        address indexed buyer,
        uint256 price,
        uint256 energy,
        address indexed recipientMeter
    );

    // Updated State
    uint256 public sellOrderCount;
    uint256 public buyOrderCount;
    uint256 public transactionCount;
    uint256 public fee;
    address public treasury;
    uint256 public spread;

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

    function createSellOrder(
        uint256 _energyAmount,
        uint256 _price,
        string memory _timestamp
    ) external nonReentrant isPaused {
        sellOrders.push(
            SellOrder(_energyAmount, _price, msg.sender, _timestamp)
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
        bool _partfill
    ) external nonReentrant isPaused {
        uint256 _fee = fee;
        uint256 price;
        if (_partfill) {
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
        buyOrders.push(
            BuyOrder(
                _energyAmount,
                _recipientMeter,
                price,
                msg.sender,
                _timestamp,
                _partfill
            )
        );
        emit Buy(
            msg.sender,
            price,
            _energyAmount,
            _recipientMeter,
            _partfill,
            buyOrders.length - 1
        );

        buyOrderCount = buyOrders.length;
    }

    function cancelBuyOrder(uint256 index) external nonReentrant isPaused {
        require(index < buyOrders.length, "Invalid index");
        require(index >= 0, "Invalid index");
        // Shift elements to the left starting from the index to be removed
        for (uint256 i = index; i < buyOrders.length - 1; i++) {
            buyOrders[i] = buyOrders[i + 1];
        }

        // Withdraw from Vault
        IEnergyVault(energyVault).withdrawTRGY(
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

    // Match orders
    function matchOrder(string memory maker) public nonReentrant isPaused {        
        for (uint256 i = 0; i < buyOrders.length - 1; i++) {
            for (uint256 j = 0; j < sellOrders.length - 1; j++) {
                if (buyOrders[i].partFill == false) {
                    uint256 priceDiff = sellOrders[j].price -
                        buyOrders[i].price;
                    bytes16 id = generateUUID();
                    if (
                        sellOrders[j].energyAmount ==
                        buyOrders[i].energyAmount &&
                        priceDiff <= spread
                    ) {
                        transactions.push(
                            Transaction(
                                string(abi.encodePacked(id)),
                                sellOrders[j].energyAmount,
                                buyOrders[i].price,
                                sellOrders[j].seller,
                                buyOrders[i].buyer,
                                buyOrders[i].recipientMeter,
                                maker,
                                string(abi.encodePacked(block.timestamp)),
                                "pending"
                            )
                        );

                        // Deduct remainders
                        if (priceDiff > 0) {
                            IEnergyVault(energyVault).withdrawTRGY(
                                treasury,
                                priceDiff
                            );
                        }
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
                            string(abi.encodePacked(id)),
                            sellOrders[sellOrders.length - 1].seller,
                            buyOrders[buyOrders.length - 1].buyer,
                            buyOrders[buyOrders.length - 1].price,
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

    function partFill() public {
        // Copy part-fill orders to the new array
        for (uint256 i = 0; i < buyOrders.length; i++) {
            if (buyOrders[i].partFill == true) {
                partfillBuyOrders.push(
                    BuyOrder(
                        buyOrders[i].energyAmount,
                        buyOrders[i].recipientMeter,
                        buyOrders[i].price,
                        buyOrders[i].buyer,
                        buyOrders[i].timestamp,
                        buyOrders[i].partFill
                    )
                );
            }
        }

        while (partfillBuyOrders.length > 0 && sellOrders.length > 0) {
            BuyOrder memory buyOrder = partfillBuyOrders[0]; // Get the first buy order
            SellOrder memory sellOrder = sellOrders[0]; // Get the first sell order
            uint256 price = sellOrder.price / sellOrder.energyAmount;
            if (sellOrder.energyAmount <= buyOrder.energyAmount) {
                // If sell order energyAmount is less than or equal to buy order energyAmount
                uint256 actualPrice = sellOrder.energyAmount * price; // Calculate the transaction price
                bytes16 id = generateUUID();
                transactions.push(
                    Transaction(
                        string(abi.encodePacked(id)),
                        sellOrder.energyAmount,
                        actualPrice,
                        sellOrder.seller,
                        buyOrder.buyer,
                        buyOrder.recipientMeter,
                        "buy",
                        string(abi.encodePacked(block.timestamp)),
                        "pending"
                    )
                );

                buyOrder.price -= actualPrice; // Update the remaining buy order price
                buyOrder.energyAmount -= sellOrder.energyAmount; // Update the remaining buy order energyAmount

                if (buyOrder.energyAmount == 0) {
                    if (buyOrder.price > 0) {
                        IEnergyVault(energyVault).withdrawTRGY(
                            treasury,
                            buyOrder.price
                        );
                    }
                    partfillBuyOrders.pop(); // Remove the fully matched buy order from the list
                    buyOrderCount -= 1;
                }

                sellOrder.energyAmount = 0; // Mark the sell order as fully matched

                if (sellOrder.energyAmount == 0) {
                    if (sellOrder.price > 0) {
                        IEnergyVault(energyVault).withdrawTRGY(
                            treasury,
                            sellOrder.price
                        );
                    }
                    sellOrders.pop(); // Remove the fully matched sell order from the list
                    sellOrderCount -= 1;
                }

                emit Trade(
                    string(abi.encodePacked(id)),
                    sellOrder.seller,
                    buyOrder.buyer,
                    actualPrice,
                    sellOrder.energyAmount,
                    buyOrder.recipientMeter,
                    transactions.length - 1
                );
            } else {
                // If sell order energyAmount is greater than buy order energyAmount
                uint256 actualPrice = buyOrder.energyAmount * price; // Calculate the transaction price
                bytes16 id = generateUUID();
                transactions.push(
                    Transaction(
                        string(abi.encodePacked(id)),
                        buyOrder.energyAmount,
                        actualPrice,
                        sellOrder.seller,
                        buyOrder.buyer,
                        buyOrder.recipientMeter,
                        "sell",
                        string(abi.encodePacked(block.timestamp)),
                        "pending"
                    )
                );

                sellOrder.price -= actualPrice; // Update the remaining sell order price
                sellOrder.energyAmount -= buyOrder.energyAmount; // Update the remaining sell order energyAmount

                if (sellOrder.energyAmount == 0) {
                    if (sellOrder.price > 0) {
                        IEnergyVault(energyVault).withdrawTRGY(
                            treasury,
                            sellOrder.price
                        );
                    }
                    sellOrders.pop(); // Remove the fully matched sell order from the list
                    sellOrderCount -= 1;
                }

                buyOrder.energyAmount = 0; // Mark the buy order as fully matched

                if (buyOrder.energyAmount == 0) {
                    if (buyOrder.price > 0) {
                        IEnergyVault(energyVault).withdrawTRGY(
                            treasury,
                            buyOrder.price
                        );
                    }
                    partfillBuyOrders.pop(); // Remove the fully matched buy order from the list
                    buyOrderCount -= 1;
                }

                emit Trade(
                    string(abi.encodePacked(id)),
                    sellOrder.seller,
                    buyOrder.buyer,
                    actualPrice,
                    buyOrder.energyAmount,
                    buyOrder.recipientMeter,
                    transactions.length - 1
                );
            }
        }
    }

    function confirmTransaction(
        string memory transactionId
    ) external nonReentrant isPaused {
        // Filter out transaction
        Transaction memory filteredTransaction;
        for (uint i = 0; i < transactions.length; i++) {
            if (
                keccak256(abi.encodePacked(transactions[i].id)) ==
                keccak256(abi.encodePacked(transactionId))
            ) {
                filteredTransaction = transactions[i];
            }
        }

        // Withdraw from Vault
        IEnergyVault(energyVault).withdrawTRGY(
            filteredTransaction.seller,
            filteredTransaction.price - fee
        );
        filteredTransaction.status = "confirmed";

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
            filteredTransaction.price - fee,
            filteredTransaction.buyer
        );

        // Increase trading Volume
        ITRGYVault(energyVault).increaseTRGYTradingVol(
            filteredTransaction.price - fee
        );

        IEnergyVault(energyVault).increaseWATTTradingVolume(
            filteredTransaction.energyAmount
        );

        emit TradeConfimed(
            filteredTransaction.id,
            filteredTransaction.seller,
            filteredTransaction.buyer,
            filteredTransaction.price - fee,
            filteredTransaction.energyAmount,
            filteredTransaction.recipientMeter
        );
    }

    function setTreasury(address _treasury) external onlyOwner isPaused {
        require(_treasury != address(0), "address cannot be a zero address");
        treasury = _treasury;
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
}

// SPDX-License-Identifier: MIT
pragma solidity ^0.8.9;

import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "@openzeppelin/contracts-upgradeable/security/ReentrancyGuardUpgradeable.sol";
import "@openzeppelin/contracts-upgradeable/access/OwnableUpgradeable.sol";
import "@openzeppelin/contracts-upgradeable/proxy/utils/Initializable.sol";

import "./interfaces/IOrderBook.sol";
import "./interfaces/IEnergyVault.sol";
import "./oracles/interfaces/IPriceOracle.sol";
import "./interfaces/ITRGYVault.sol";

contract OrderBook is
    Initializable,
    IOrderBook,
    ReentrancyGuardUpgradeable,
    OwnableUpgradeable
{
    bool public paused;
    address public energyVault;
    address public TRGY;

    address PriceOracle;
    struct BuyOrder {
        uint256 energyAmount;
        address recipientMeter;
        uint256 price;
        address buyer;
        string timestamp;
        bool parfill;
    }
    BuyOrder[] public buyOrders;

    struct SellOrder {
        uint256 energyAmount;
        uint256 price;
        address seller;
        string timestamp;
    }
    SellOrder[] public sellOrders;

    struct Transaction {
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
        address indexed seller,
        address indexed buyer,
        uint256 price,
        uint256 energy,
        address indexed recipientMeter,
        uint256 index
    );

    event TradeConfimed(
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
        IEnergyVault(energyVault).deductTRGYPool(buyOrders[buyOrders.length - 1].price, msg.sender);

        // Remove the last element
        buyOrders.pop();
        buyOrderCount -= 1;
    }

    // Buy energy
    function buyEnergy(
        uint256 sellIndex,
        uint256 buyIndex,
        string memory maker,
        string memory timestamp
    ) public nonReentrant isPaused {
        require(sellIndex < sellOrders.length, "Invalid index");
        require(sellIndex >= 0, "Invalid index");

        require(buyIndex < sellOrders.length, "Invalid index");
        require(buyIndex >= 0, "Invalid index");

        transactions.push(
            Transaction(
                sellOrders[sellIndex].energyAmount,
                sellOrders[sellIndex].price,
                sellOrders[sellIndex].seller,
                buyOrders[buyIndex].buyer,
                buyOrders[buyIndex].recipientMeter,
                maker,
                timestamp,
                "pending"
            )
        );

        transactionCount = transactions.length;
        // Destroy orders
        // Shift elements to the left starting from the index to be removed
        for (uint256 i = sellIndex; i < sellOrders.length - 1; i++) {
            sellOrders[i] = sellOrders[i + 1];
        }

        for (uint256 i = buyIndex; i < buyOrders.length - 1; i++) {
            buyOrders[i] = buyOrders[i + 1];
        }

        emit Trade(
            sellOrders[sellOrders.length - 1].seller,
            buyOrders[buyOrders.length - 1].buyer,
            sellOrders[sellOrders.length - 1].price - fee,
            sellOrders[sellOrders.length - 1].energyAmount,
            buyOrders[buyOrders.length - 1].recipientMeter,
            transactions.length - 1
        );
        // Remove the last element
        sellOrders.pop();
        buyOrders.pop();
    }

    function confirmTransaction(uint256 index) external nonReentrant isPaused {
        // Deduct fee
        IEnergyVault(energyVault).withdrawTRGY(treasury, fee);
        // Withdraw from Vault
        IEnergyVault(energyVault).withdrawTRGY(
            transactions[index].seller,
            transactions[index].price - fee
        );
        transactions[index].status = "confirmed";

        IEnergyVault(energyVault).addWATTUserBalance(
            msg.sender,
            transactions[index].energyAmount
        );

        // Deduct from the pool
        IEnergyVault(energyVault).deductWATTPool(
            transactions[index].energyAmount,
            msg.sender
        );
        IEnergyVault(energyVault).deductTRGYPool(transactions[index].price - fee, transactions[index].buyer);


        // Increase trading Volume
        ITRGYVault(energyVault).increaseTRGYTradingVol(
            transactions[index].price - fee
        );

        IEnergyVault(energyVault).increaseWATTTradingVolume(
            transactions[index].energyAmount
        );

        emit TradeConfimed(
            transactions[index].seller,
            transactions[index].buyer,
            transactions[index].price - fee,
            transactions[index].energyAmount,
            transactions[index].recipientMeter
        );
    }

    function addPriceOracle(address _oracle) external onlyOwner isPaused {
        require(_oracle != address(0), "address cannot be a zero address");
        PriceOracle = _oracle;
    }

    function setTreasury(address _treasury) external onlyOwner isPaused {
        require(_treasury != address(0), "address cannot be a zero address");
        treasury = _treasury;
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

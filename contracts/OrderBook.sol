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
    event Buy(address indexed _user, uint256 price, uint256 energy, address indexed recipientMeter);

    event Sell(address indexed _user, uint256 price, uint256 energy);

    event Trade(address indexed seller, address indexed buyer, uint256 price, uint256 energy, address indexed recipientMeter);

    event TradeConfimed(address indexed seller, address indexed buyer, uint256 price, uint256 energy, address indexed recipientMeter);

    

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
        if (_price > 0) {
            sellOrders.push(
                SellOrder(_energyAmount, _price, msg.sender, _timestamp)
            );
            IEnergyVault(energyVault).addWATTPool(_energyAmount, msg.sender);
            IEnergyVault(energyVault).deductWATTUserBalance(
                msg.sender,
                _energyAmount
            );
            emit Sell(msg.sender, _price, _energyAmount);
        } else {
            uint256 price = IPriceOracle(PriceOracle).getPrice(msg.sender);
            sellOrders.push(
                SellOrder(_energyAmount, price, msg.sender, _timestamp)
            );
            IEnergyVault(energyVault).addWATTPool(_energyAmount, msg.sender);
            IEnergyVault(energyVault).deductWATTUserBalance(
                msg.sender,
                _energyAmount
            );
            emit Sell(msg.sender, price, _energyAmount);
        }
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
    }

    function createBuyOrder(
        uint256 _energyAmount,
        uint256 _price,
        string memory _timestamp,
        address _recipientMeter
    ) external nonReentrant isPaused {
        if (_price > 0) {
            bool buySuccess = IERC20(TRGY).transferFrom(
                msg.sender,
                energyVault,
                _price
            );
            if (!buySuccess) revert();
            
            IEnergyVault(energyVault).addTRGYPool(_price, msg.sender);
            buyOrders.push(
                BuyOrder(_energyAmount, _recipientMeter, _price, msg.sender, _timestamp)
            );
            emit Buy(msg.sender, _price, _energyAmount, _recipientMeter);
        } else {
            uint256 price = IPriceOracle(PriceOracle).getPrice(msg.sender);
             bool buySuccess = IERC20(TRGY).transferFrom(
                msg.sender,
                energyVault,
                price
            );
            if (!buySuccess) revert();

            IEnergyVault(energyVault).addTRGYPool(price, msg.sender);
            buyOrders.push(
                BuyOrder(_energyAmount, _recipientMeter, price, msg.sender, _timestamp)
            );
            emit Buy(msg.sender, price, _energyAmount, _recipientMeter);
        }
    }

    function cancelBuyOrder(uint256 index) external nonReentrant isPaused {
        require(index < buyOrders.length, "Invalid index");
        require(index >= 0, "Invalid index");
        // Shift elements to the left starting from the index to be removed
        for (uint256 i = index; i < buyOrders.length - 1; i++) {
            buyOrders[i] = buyOrders[i + 1];
        }

        // Withdraw from Vault
        IEnergyVault(energyVault).withdrawTRGY(msg.sender, buyOrders[buyOrders.length - 1].price);

        // Remove the last element
        buyOrders.pop();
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
        
        transactions.push(Transaction(
              sellOrders[sellIndex].energyAmount,
              sellOrders[sellIndex].price,
              sellOrders[sellIndex].seller,
              buyOrders[buyIndex].buyer,
              buyOrders[buyIndex].recipientMeter,
              maker,
              timestamp,
              "pending"
        ));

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
           sellOrders[sellOrders.length - 1].price,
           sellOrders[sellOrders.length - 1].energyAmount,
           buyOrders[buyOrders.length - 1].recipientMeter
        );
        // Remove the last element
        sellOrders.pop();
        buyOrders.pop();
    }



    function confirmTransaction(
        uint256 index
    ) external nonReentrant isPaused {
          // Withdraw from Vault
        IEnergyVault(energyVault).withdrawTRGY(transactions[index].seller, transactions[index].price);
        transactions[index].status = "confirmed";

        IEnergyVault(energyVault).addWATTUserBalance(
            msg.sender,
            transactions[index].energyAmount
        );
        IEnergyVault(energyVault).deductWATTPool(
            transactions[index].energyAmount,
            msg.sender
        );

        // Increase trading Volume
        ITRGYVault(energyVault).increaseTRGYTradingVol(transactions[index].price);
        IEnergyVault(energyVault).increaseWATTTradingVolume(transactions[index].energyAmount);
        emit TradeConfimed(
           transactions[index].seller,
           transactions[index].buyer,
           transactions[index].price,
           transactions[index].energyAmount,
           transactions[index].recipientMeter
        );
    }

    function addPriceOracle(address _oracle) external onlyOwner isPaused {
        require(_oracle != address(0), "address cannot be a zero address");
        PriceOracle = _oracle;
    }

    function pauseBook() external nonReentrant onlyOwner {
        paused = true;
    }

    function unPauseBook() external nonReentrant onlyOwner {
        paused = false;
    }
}

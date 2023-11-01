// SPDX-License-Identifier: MIT
pragma solidity ^0.8.9;

import "@openzeppelin/contracts-upgradeable/security/ReentrancyGuardUpgradeable.sol";
import "@openzeppelin/contracts-upgradeable/access/OwnableUpgradeable.sol";
import "@openzeppelin/contracts-upgradeable/proxy/utils/Initializable.sol";

import "./interfaces/IOrderBook.sol";
import "./interfaces/IEnergyVault.sol";
import "./oracles/interfaces/IPriceOracle.sol";

contract OrderBook is
    Initializable,
    IOrderBook,
    ReentrancyGuardUpgradeable,
    OwnableUpgradeable
{
    bool public paused;
    address public energyVault;

    address PriceOracle;
    struct BuyOrder {
        uint256 energyAmount;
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

    // Events
    event Buy(address indexed _user, uint256 price, uint256 energy);

    event Sell(address indexed _user, uint256 price, uint256 energy);

    // Initialize
    function init(address _energyVault) external initializer {
        energyVault = _energyVault;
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
            sellOrders.push(SellOrder(_energyAmount, _price, msg.sender, _timestamp));
            IEnergyVault(energyVault).createListing(
                _energyAmount,
                _price,
                msg.sender
            );
            emit Sell(msg.sender, _price, _energyAmount);
        } else {
            uint256 price = IPriceOracle(PriceOracle).getPrice(msg.sender);
            sellOrders.push(SellOrder(_energyAmount, price, msg.sender, _timestamp));
            IEnergyVault(energyVault).createListing(
                _energyAmount,
                price,
                msg.sender
            );
            emit Sell(msg.sender, price, _energyAmount);
        }
    }

    function createBuyOrder(
        uint256 _energyAmount,
        uint256 _price,
        string memory _timestamp
    ) external nonReentrant isPaused {
          if (_price > 0) {
               buyOrders.push(BuyOrder(_energyAmount, _price, msg.sender, _timestamp));
               emit Buy(msg.sender, _price, _energyAmount);
          } else {
            uint256 price = IPriceOracle(PriceOracle).getPrice(msg.sender);
            buyOrders.push(BuyOrder(_energyAmount, price, msg.sender, _timestamp));
            emit Buy(msg.sender, price, _energyAmount);
          }
     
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

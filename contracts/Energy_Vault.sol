// SPDX-License-Identifier:MIT
pragma solidity ^0.8.9;

import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "@openzeppelin/contracts-upgradeable/security/ReentrancyGuardUpgradeable.sol";
import "@openzeppelin/contracts-upgradeable/access/OwnableUpgradeable.sol";
import "@openzeppelin/contracts-upgradeable/proxy/utils/Initializable.sol";
import "@openzeppelin/contracts-upgradeable/utils/math/SafeMathUpgradeable.sol";

import "./tokens/interfaces/IWATT.sol";
import "./tokens/interfaces/IDRR.sol";
import "./interfaces/IGasStation.sol";
import "./interfaces/IEnergyVault.sol";
import "./interfaces/ITRGYVault.sol";

contract Energy_Vault is
    Initializable,
    IEnergyVault,
    ReentrancyGuardUpgradeable,
    OwnableUpgradeable
{
    address public WATT;
    address public DRR;

    address gasStation;
    bool public paused;

    address orderBook;

    mapping(address => uint256) public wattUserBalance;
    uint256 public wattNetMintGlobal;
    mapping(address => uint256) public drrUserBalance;
    uint256 public drrNetMintGlobal;
    uint256 totalWATTBurnt;
    uint256 totalDRRBurnt;
    address[] public mintersAddresses;
    uint256 public wattTradingVolume;
    uint256 public drrTradingVolume;

    address public TRGY;
    address TRGYVault;
    mapping(address => uint256) public wattTradingPool;
    mapping(address => uint256) public trgyTradingPool;

    /**
     * Events
     */
    event Mint(
        address indexed _account,
        address indexed _Token,
        uint256 _amount
    );

    event Burn(
        address indexed _account,
        address indexed _Token,
        uint256 _amount
    );

    // Initialize
    function vault_init(
        address _WATT,
        address _DRR,
        address _gasStation
    ) external initializer {
        WATT = _WATT;
        DRR = _DRR;
        gasStation = _gasStation;
        paused = false;
        __Ownable_init();
    }

    // Modifiers
    modifier isPaused() {
        require(!paused, "All activities have been haulted");
        _;
    }

    modifier onlyOrderBook(){
         require(msg.sender == orderBook, "You are not permitted to perform this action");
        _;
    }

    // Mint WATT tokens
    function mintWATT(uint256 _amount) external nonReentrant isPaused {
        bool transferSuccess = IWATT(WATT).mint(address(this), _amount);
        if (!transferSuccess) revert();
        /**
         * if this is user's first mint, add to minters list
         */
        address _account = IGasStation(gasStation).getUserAddress(msg.sender);
        if (wattUserBalance[_account] == 0) {
            mintersAddresses.push(_account);
        }
        wattUserBalance[_account] += _amount;
        wattNetMintGlobal += _amount;
        emit Mint(_account, WATT, _amount);
    }

    // Burn WATT tokens
    function burnWATT(uint256 _amount) external nonReentrant isPaused {
        bool burnSuccess = IWATT(WATT).burn(address(this), _amount);
        if (!burnSuccess) revert();
        address _account = IGasStation(gasStation).getUserAddress(msg.sender);

        if(wattUserBalance[_account] <  _amount){
            wattUserBalance[_account] = 0;
        } else {
            wattUserBalance[_account] -= _amount;
        }

        if( wattNetMintGlobal <  _amount){
             wattNetMintGlobal = 0;
        } else {
             wattNetMintGlobal -= _amount;
        }
        emit Burn(_account, WATT, _amount);
    }

    // Mint DRR tokens
    function mintDRR(uint256 _amount) external nonReentrant isPaused {
        bool transferSuccess = IDRR(DRR).mint(msg.sender, _amount);
        if (!transferSuccess) revert();
        /**
         * if this is user's first mint, add to minters list
         */
        drrNetMintGlobal += _amount;
        emit Mint(msg.sender, DRR, _amount);
    }

    // Burn DRRtokens
    function burnDRR(uint256 _amount) external nonReentrant isPaused {
        bool burnSuccess = IDRR(DRR).burn(msg.sender, _amount);
        if (!burnSuccess) revert();
          if(drrNetMintGlobal <  _amount){
            drrNetMintGlobal = 0;
        } else {
            drrNetMintGlobal -= _amount;
        }
        emit Burn(msg.sender, DRR, _amount);
    }

    function addTRGYPool(uint256 _amount, address _user) external nonReentrant isPaused {
        trgyTradingPool[_user] += _amount;
    }
    function deductTRGYPool(uint256 _amount, address _user) external nonReentrant isPaused {
        if(trgyTradingPool[_user] <  _amount){
            trgyTradingPool[_user] = 0;
        } else {
            trgyTradingPool[_user] -= _amount;
        }
    }

    function addWATTPool(uint256 _amount, address _user) external nonReentrant isPaused {
         wattTradingPool[_user] += _amount;
    }

    function deductWATTPool(uint256 _amount, address _user) external nonReentrant isPaused {
        if(wattTradingPool[_user] < _amount){
            wattTradingPool[_user] = 0;
        } else {
            wattTradingPool[_user] -= _amount;
        }
    }

    function addWATTUserBalance(address _user, uint256 _amount) external nonReentrant isPaused  {
        wattUserBalance[_user] += _amount;
    }
    function deductWATTUserBalance(address _user, uint256 _amount) external nonReentrant isPaused  {
        wattUserBalance[_user] += _amount;
    }

    function withdrawTRGY(address _user, address recipient, uint256 _amount) external nonReentrant isPaused  {
        // Approve the user to withdraw
        IERC20(TRGY).approve(address(this), _amount);
        
        // Withdraw the TRGY
        bool withdawSuccess = IERC20(TRGY).transferFrom(
                address(this),
                recipient,
                _amount
            );
        if (!withdawSuccess) revert();

        // Remove from Pool
         if(trgyTradingPool[_user] > _amount){
            trgyTradingPool[_user] -= _amount;
        } else {
            trgyTradingPool[_user] = 0;
        }
       
    }


    function increaseWATTTradingVolume(uint256 _amount) external nonReentrant isPaused  {
        wattTradingVolume += _amount;
    }


    // Control functuons
    function setTRGY(address _TRGY) external nonReentrant onlyOwner {
        require(_TRGY != address(0), "address cannot be a zero address");
        TRGY = _TRGY;
    }

    function setTRGYVault(address _TRGYVault) external nonReentrant onlyOwner {
        require(_TRGYVault != address(0), "address cannot be a zero address");
        TRGYVault = _TRGYVault;
    }

    function registerOrderBook(address _orderBook) external nonReentrant onlyOwner {
        require(_orderBook != address(0), "address cannot be a zero address");
        orderBook = _orderBook;
    }

    function pauseVault() external nonReentrant onlyOwner {
        paused = true;
    }

    function unPauseVault() external nonReentrant onlyOwner {
        paused = false;
    }

    // Add PriceOracle vault
    function format(uint256 _value) internal pure returns (uint256) {
        return _value * 10 ** 18;
    }
}

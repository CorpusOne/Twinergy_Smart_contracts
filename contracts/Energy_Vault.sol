// SPDX-License-Identifier:MIT
pragma solidity ^0.8.9;

import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "@openzeppelin/contracts-upgradeable/security/ReentrancyGuardUpgradeable.sol";
import "@openzeppelin/contracts-upgradeable/access/OwnableUpgradeable.sol";
import "@openzeppelin/contracts-upgradeable/proxy/utils/Initializable.sol";

import "./libraries/WadRayMath.sol";
import "./oracles/interfaces/IPriceOracle.sol";
import "./tokens/interfaces/IWATT.sol";
import "./tokens/interfaces/IDRR.sol";
import "./interfaces/IGasStation.sol";


contract Energy_Vault is Initializable, ReentrancyGuardUpgradeable, OwnableUpgradeable {
    address WATT;
    address DRR;

    address PriceOracle;
    address gasStation;
    bool public paused;

    mapping(address => uint256) public wattUserBalance;
    uint256 public wattNetMintGlobal;
    mapping(address => uint256) public drrUserBalance;
    uint256 public drrNetMintGlobal;
    uint256 totalWATTBurnt;
    uint256 totalDRRBurnt;
    address[] public mintersAddresses;
    uint256 public wattTradingVolume;
    uint256 public drrTradingVolume;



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
    modifier isPaused {
        require(!paused, "All activities have been haulted");
        _;
    }

    // Mint WATT tokens
    function mintWATT(uint256 _amount) external nonReentrant onlyOwner isPaused {
        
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
        wattTradingVolume += _amount;
        wattNetMintGlobal += _amount;
        emit Mint(_account, WATT, _amount);
    }

    // Burn WATT tokens
    function burnWATT(uint256 _amount) external nonReentrant onlyOwner isPaused {
        
        bool burnSuccess = IWATT(WATT).burn(address(this), _amount);
        if (!burnSuccess) revert();
        address _account = IGasStation(gasStation).getUserAddress(msg.sender);
        wattUserBalance[_account] -= _amount;
        wattTradingVolume -= _amount;
        wattNetMintGlobal -= _amount;
        emit Burn(_account, WATT, _amount);
    }

    // Mint DRR tokens
    function mintDRR(uint256 _amount) external nonReentrant onlyOwner isPaused {
        
        bool transferSuccess = IDRR(DRR).mint(address(this), _amount);
        if (!transferSuccess) revert();
         /**
         * if this is user's first mint, add to minters list
         */
        address _account = IGasStation(gasStation).getUserAddress(msg.sender);
        if (drrUserBalance[_account] == 0) {
            mintersAddresses.push(_account);
        }
        drrUserBalance[_account] += _amount;
        drrTradingVolume += _amount;
        drrNetMintGlobal += _amount;

        emit Mint(_account, DRR, _amount);
    }
    
    // Burn DRR tokens
    function burnDRR(uint256 _amount) external nonReentrant onlyOwner isPaused {
        bool burnSuccess = IDRR(DRR).burn(address(this), _amount);
        if (!burnSuccess) revert();
        address _account = IGasStation(gasStation).getUserAddress(msg.sender);  
        drrUserBalance[_account] -= _amount;
        drrTradingVolume -= _amount;
        drrNetMintGlobal -= _amount;
        emit Burn(_account, DRR, _amount);
    }

    // Send WATT
    function sendWATT(uint256 _amount, address _account) external nonReentrant onlyOwner isPaused {
        require(wattUserBalance[msg.sender] >= _amount, "Insufficient Balance");
        wattUserBalance[_account] += _amount;
        wattUserBalance[msg.sender] -= _amount;
        wattTradingVolume += _amount;
    }

     // Send DRR
    function sendDRR(uint256 _amount, address _account) external nonReentrant onlyOwner isPaused {
        require(drrUserBalance[msg.sender] >= _amount, "Insufficient Balance");
        drrUserBalance[_account] += _amount;
        drrUserBalance[msg.sender] -= _amount;
        drrTradingVolume += _amount;
    }


    // Control functuons
    function pauseVault() external nonReentrant onlyOwner returns(bool){
       paused = true;
       return true;
    }

    function unPauseVault() external nonReentrant onlyOwner returns(bool){
       paused = false;
       return false;
    }

    // Add PriceOracle vault
    function addPriceOracle(address _oracle) external onlyOwner isPaused {
        require(_oracle != address(0), "address cannot be a zero address");
        PriceOracle = _oracle;
    }


   
}
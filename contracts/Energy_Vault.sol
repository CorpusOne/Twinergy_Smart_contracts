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


contract Energy_Vault is Initializable, ReentrancyGuardUpgradeable, OwnableUpgradeable {
    address WATT;
    address DRR;

    address PriceOracle;
    bool public paused;

    mapping(address => uint256) public wattNetMintUser;
    uint256 public wattNetMintGlobal;
    mapping(address => uint256) public drrNetMintUser;
    uint256 public drrNetMintGlobal;
    uint256 totalWATTBurnt;
    uint256 totalDRRBurnt;
    address[] public mintersAddresses;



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
        address _DRR
        ) external initializer {
        WATT = _WATT;
        DRR = _DRR;
        paused = false;
        __Ownable_init();
    }

      // Modifiers
    modifier isPaused {
        require(!paused, "All activities have been haulted");
        _;
    }

    // Mint WATT tokens
    function mintWATT(uint256 _amount, address _account) external nonReentrant onlyOwner isPaused {
        uint256 amtWithDecimal = _getDecimal(_amount);
        bool transferSuccess = IWATT(WATT).mint(address(this), amtWithDecimal);
        if (!transferSuccess) revert();
         /**
         * if this is user's first mint, add to minters list
         */
        if (wattNetMintUser[_account] == 0) {
            mintersAddresses.push(_account);
        }
        wattNetMintUser[_account] += _amount;

        wattNetMintGlobal += _amount;
        emit Mint(_account, WATT, _amount);
    }

    // Burn WATT tokens
    function burnWATT(uint256 _amount, address _account) external nonReentrant onlyOwner isPaused {
        uint256 amtWithDecimal = _getDecimal(_amount);
        bool burnSuccess = IWATT(WATT).burn(address(this), amtWithDecimal);
        if (!burnSuccess) revert();

        wattNetMintUser[_account] -= _amount;

        wattNetMintGlobal -= _amount;
        emit Burn(_account, WATT, _amount);
    }

    // Mint DRR tokens
    function mintDRR(uint256 _amount, address _account) external nonReentrant onlyOwner isPaused {
        uint256 amtWithDecimal = _getDecimal(_amount);
        bool transferSuccess = IDRR(DRR).mint(address(this), amtWithDecimal);
        if (!transferSuccess) revert();
         /**
         * if this is user's first mint, add to minters list
         */
        if (drrNetMintUser[_account] == 0) {
            mintersAddresses.push(_account);
        }
        drrNetMintUser[_account] += _amount;

        drrNetMintGlobal += _amount;
        emit Mint(_account, DRR, _amount);
    }
    
    // Burn DRR tokens
    function burnDRR(uint256 _amount, address _account) external nonReentrant onlyOwner isPaused {
        uint256 amtWithDecimal = _getDecimal(_amount);
        bool burnSuccess = IDRR(DRR).burn(address(this), amtWithDecimal);
        if (!burnSuccess) revert();

        drrNetMintUser[_account] -= _amount;

        drrNetMintGlobal -= _amount;
        emit Burn(_account, DRR, _amount);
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


    // Utility functions
    function _getDecimal(uint256 amount) internal virtual returns (uint256) {
        uint256 decimalAmount;
        decimalAmount = amount * 1e18;
        return decimalAmount;
    }

}
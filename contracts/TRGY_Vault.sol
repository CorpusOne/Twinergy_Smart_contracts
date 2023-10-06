// SPDX-License-Identifier: MIT
pragma solidity ^0.8.9;

import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "@openzeppelin/contracts-upgradeable/security/ReentrancyGuardUpgradeable.sol";
import "@openzeppelin/contracts-upgradeable/access/OwnableUpgradeable.sol";
import "@openzeppelin/contracts-upgradeable/proxy/utils/Initializable.sol";

import "./tokens/interfaces/ITRGY.sol";
import "./oracles/interfaces/IPriceOracle.sol";
import "./interfaces/ITreasury.sol";
import "./libraries/WadRayMath.sol";
import "./interfaces/ITRGYVault.sol";

contract TRGY_Vault is ITRGYVault,
    Initializable,
    ReentrancyGuardUpgradeable,
    OwnableUpgradeable
{
    address TRGY;
    address FTM;

    uint256 mintCap;
    uint256 burnCap;

    address PriceOracle;

    uint256 private constant MULTIPLIER = 1e4;

    address treasury;
    address[] public _blacklistedAddresses;

    mapping(address => uint256) lockedTokens;
    bool public paused;

    mapping(address => uint256) public netMintUser;
    uint256 public netMintGlobal;
    uint256 totalBurnt;

    mapping(address => uint256) public userFTMBalance;

    uint256 public totalFTM;
    address[] public mintersAddresses;
    uint256 public trgyTradingVolume;

    /**
     * Events
     */
    event Mint(
        address indexed _account,
        address indexed _Token,
        uint256 _amount
    );
    event Deposit(
        address indexed _account,
        address indexed _token,
        uint256 _depositAmount
    );
    event Withdraw(
        address indexed _account,
        address indexed _token,
        uint256 _amount
    );
    event AddAddressToBlacklist(address _address);
    event RemoveAddressFromBlacklist(address _address);

    function vault_init(
        address _TRGY,
        address _FTM,
        uint256 _mintCap,
        uint256 _burnCap,
        address _treasury
    ) external initializer {
        TRGY = _TRGY;
        FTM = _FTM;
        mintCap = _mintCap;
        burnCap = _burnCap;
        treasury = _treasury;
        paused = false;
        __Ownable_init();
    }

    // Modifiers
    modifier isPaused() {
        require(!paused, "All activities have been haulted");
        _;
    }

    // main functions
    function mint(uint256 _depositAmount) external nonReentrant isPaused {
        blockBlacklistedAddresses();

        require(
            IERC20(FTM).balanceOf(msg.sender) >= _depositAmount,
            "Insufficient balance"
        );

        // transfer FTM tokens from user wallet to vault contract
        bool transferSuccess = IERC20(FTM).transferFrom(
            msg.sender,
            treasury,
            _depositAmount
        );

        if (!transferSuccess) revert();

        ITreasury(treasury).increaseBalance(_depositAmount);

        userFTMBalance[msg.sender] += _depositAmount;

        totalFTM += _depositAmount;
        /**
         * if this is user's first mint, add to minters list
         */
        if (netMintUser[msg.sender] == 0) {
            mintersAddresses.push(msg.sender);
        }
        // uint256 FTMEUR =  WadRayMath.wadDiv(IPriceOracle(PriceOracle).getFTMEUR(), MULTIPLIER);
        uint256 _mintAmount = _depositAmount;

        ITRGY(TRGY).mint(msg.sender, _mintAmount);

        netMintUser[msg.sender] += _mintAmount;

        netMintGlobal += _mintAmount;
        trgyTradingVolume += _mintAmount;

        emit Mint(msg.sender, TRGY, _mintAmount);

        emit Deposit(msg.sender, FTM, _depositAmount);
    }

    function withdraw(
        uint256 _amount,
        string memory _currency
    ) external nonReentrant isPaused {
        require(
            IERC20(TRGY).balanceOf(msg.sender) >= _amount,
            "Insufficient balance"
        );

        // Burn TRGY token
        bool burnSuccess = ITRGY(TRGY).burn(msg.sender, _amount);
        if (burnSuccess) {
            ITreasury(treasury).repay(msg.sender, _amount, _currency);
            emit Withdraw(msg.sender, FTM, _amount);
        }
        trgyTradingVolume -= _amount;
    }

    // Control functuons
    function pauseVault() external nonReentrant {
        paused = true;
    }

    function unPauseVault() external nonReentrant {
        paused = false;
    }

    function addPriceOracle(address _address) external nonReentrant onlyOwner {
        require(_address != address(0), "address cannot be a zero address");
        PriceOracle = _address;
    }

    function setMintCap(uint256 _value) external nonReentrant onlyOwner {
        mintCap = _value;
    }

    function setBurnCap(uint256 _value) external nonReentrant onlyOwner {
        burnCap = _value;
    }

    /**
     * Add from blacklist
     */
    function blacklistAddress(
        address _add
    ) external nonReentrant onlyOwner returns (bool) {
        _blacklistedAddresses.push(_add);
        emit AddAddressToBlacklist(_add);
        return true;
    }

    /**
     * Remove from blacklist
     */
    function removeAddressFromBlacklist(address _address) external onlyOwner {
        bool isAddressBlacklisted = checkForBlacklistedAddress(_address);

        require(
            isAddressBlacklisted == true,
            "address is not a blacklisted address"
        );

        uint256 index;

        for (uint256 i = 0; i < _blacklistedAddresses.length; i++) {
            if (_blacklistedAddresses[i] == _address) {
                index = i;
            }
        }

        _blacklistedAddresses[index] = _blacklistedAddresses[
            _blacklistedAddresses.length - 1
        ];
        _blacklistedAddresses.pop();
        emit RemoveAddressFromBlacklist(_address);
    }
    function increaseTRGYTradingVol(uint256 amount) external nonReentrant isPaused {
        trgyTradingVolume += amount;
     }
    function decreaseTRGYTradingVol(uint256 amount) external nonReentrant isPaused {
        trgyTradingVolume -= amount;
     }
    /**
     * Check for blacklisted address
     */
 
    function checkForBlacklistedAddress(
        address _address
    ) public view returns (bool) {
        for (uint256 i = 0; i < _blacklistedAddresses.length; i++) {
            if (_blacklistedAddresses[i] == _address) {
                return true;
            }
        }
        return false;
    }

    function blockBlacklistedAddresses() internal view {
        for (uint i = 0; i < _blacklistedAddresses.length; i++) {
            if (msg.sender == _blacklistedAddresses[i]) {
                revert("address blacklisted");
            }
        }
    }
}

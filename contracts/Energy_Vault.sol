// SPDX-License-Identifier:MIT
pragma solidity ^0.8.9;

import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "@openzeppelin/contracts-upgradeable/security/ReentrancyGuardUpgradeable.sol";
import "@openzeppelin/contracts-upgradeable/access/OwnableUpgradeable.sol";
import "@openzeppelin/contracts-upgradeable/proxy/utils/Initializable.sol";
import "@openzeppelin/contracts-upgradeable/utils/math/SafeMathUpgradeable.sol";

import "./oracles/interfaces/IPriceOracle.sol";
import "./tokens/interfaces/IWATT.sol";
import "./tokens/interfaces/IDRR.sol";
import "./interfaces/IGasStation.sol";
import "./interfaces/ITRGYVault.sol";
import "./interfaces/ILEMPrice.sol";

contract Energy_Vault is
    Initializable,
    ReentrancyGuardUpgradeable,
    OwnableUpgradeable
{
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

    address TRGY;
    address TRGYVault;
    struct Listing {
        uint256 energyAmount;
        uint256 price;
        address seller;
        uint256 sellerIndex;
        uint256 globalIndex;
    }
    mapping(address => Listing[]) public listings;
    Listing[] public globalListings;
    mapping(address => uint256) public wattTradingPool;
    mapping(address => uint256) public trgPool;
    struct Transaction {
        string status;
        address recipientMeter;
        address buyer;
        address seller;
        uint256 price;
        uint256 energyAmount;
    }
    mapping(address => Transaction) public transaction;
    address LemPrice;
    uint256 public globalCounts;
    mapping(address => uint) public userlistCount;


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

    event Trade(
        string action,
        address indexed _user,
        uint256 price,
        uint256 energy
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
        wattUserBalance[_account] -= _amount;
        wattNetMintGlobal -= _amount;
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

        drrNetMintGlobal -= _amount;
        emit Burn(msg.sender, DRR, _amount);
    }

    // Create Listing
    function createListing(
        uint256 _energyAmount
    ) external nonReentrant isPaused {
        require(
            wattUserBalance[msg.sender] >= _energyAmount,
            "Insufficient WATT balance"
        );
        uint256 _price = IPriceOracle(PriceOracle).getPrice(msg.sender);
        uint256 _globalIndex = globalListings.length;
        uint256 _sellerIndex = listings[msg.sender].length;


        listings[msg.sender].push(
            Listing(
                _energyAmount,
                _price,
                msg.sender,
                _sellerIndex,
                _globalIndex
            )
        );
        globalListings.push(
            Listing(
                _energyAmount,
                _price,
                msg.sender,
                _sellerIndex,
                _globalIndex
            )
        );
        wattUserBalance[msg.sender] -= _energyAmount;
        wattTradingPool[msg.sender] += _energyAmount;
        userlistCount[msg.sender] += 1;
        globalCounts += 1;
        emit Trade("New Listing Created", msg.sender, _price, _energyAmount);
    }

    function cancelListing(uint256 index) external nonReentrant isPaused {
        require(index < listings[msg.sender].length, "Invalid index");
        require(index >= 0, "Invalid index");
        // Shift elements to the left starting from the index to be removed
        Listing memory listing = listings[msg.sender][index];
        for (uint256 i = index; i < listings[msg.sender].length - 1; i++) {
            listings[msg.sender][i] = listings[msg.sender][i + 1];
        }
        for (
            uint256 i = listing.globalIndex;
            i < globalListings.length - 1;
            i++
        ) {
            globalListings[i] = globalListings[i + 1];
        }

        wattUserBalance[msg.sender] += globalListings[globalListings.length - 1]
            .energyAmount;
        wattTradingPool[msg.sender] -= globalListings[globalListings.length - 1]
            .energyAmount;
        // Remove the last element
        listings[msg.sender].pop();
        globalListings.pop();
    }

    // Buy energy
    function buyEnergy(
        address seller,
        uint256 index,
        address recipientMeter
    ) external nonReentrant isPaused {
        require(
            keccak256(abi.encodePacked(transaction[recipientMeter].status)) == keccak256(abi.encodePacked("confirmed")),
            "You have a pending transaction !!"
        );
        require(index < globalListings.length, "Invalid index");
        require(index >= 0, "Invalid index");
        // send TRGY
        bool buySuccess = IERC20(TRGY).transferFrom(
            msg.sender,
            address(this),
            globalListings[index].price
        );
        if (!buySuccess) revert();

        // Add to pool
        wattTradingPool[seller] -= globalListings[index].energyAmount;
        trgPool[seller] += globalListings[index].price;
        ITRGYVault(TRGYVault).increaseTRGYTradingVol(
            globalListings[index].price
        );

        // Resister transaction
        transaction[recipientMeter] = Transaction(
            "pending",
            recipientMeter,
            msg.sender,
            seller,
            globalListings[index].price,
            globalListings[index].energyAmount
        );

        // Destroy Listing
        // Shift elements to the left starting from the index to be removed
        uint256 sellerIndex = globalListings[index].sellerIndex;
        for (uint256 i = sellerIndex; i < listings[seller].length - 1; i++) {
            listings[seller][i] = listings[seller][i + 1];
        }
        for (uint256 i = index; i < globalListings.length - 1; i++) {
            globalListings[i] = globalListings[i + 1];
        }
        emit Trade(
            "Listing bought",
            msg.sender,
            globalListings[index].price,
            globalListings[index].energyAmount
        );
        // Remove the last element
        listings[seller].pop();
        globalListings.pop();
    }

    function confirmTransaction() external nonReentrant isPaused {
        IERC20(TRGY).approve(address(this), transaction[msg.sender].price);
        bool buySuccess = IERC20(TRGY).transferFrom(
            address(this),
            transaction[msg.sender].seller,
            transaction[msg.sender].price
        );
        if (!buySuccess) revert();
        transaction[msg.sender].status = "confirmed";
        wattUserBalance[msg.sender] += transaction[msg.sender].energyAmount;
        wattTradingVolume += transaction[msg.sender].energyAmount;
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

    function pauseVault() external nonReentrant onlyOwner {
        paused = true;
    }

    function unPauseVault() external nonReentrant onlyOwner {
        paused = false;
    }

    // Add PriceOracle vault
    function addPriceOracle(address _oracle) external onlyOwner isPaused {
        require(_oracle != address(0), "address cannot be a zero address");
        PriceOracle = _oracle;
    }

    function addLEMPriceOracle(address _oracle) external onlyOwner isPaused {
        require(_oracle != address(0), "address cannot be a zero address");
        LemPrice = _oracle;
    }

    function format(uint256 _value) internal pure returns (uint256) {
        return _value * 10**18;
    }
}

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
    }
    Listing[] public listings;
    mapping(address => uint256) public wattTradingPool;
    mapping(address => uint256) public trgPool;
    struct Transaction {
        string status;
        address recipientMeter;
        address buyer;
        address seller;
        uint256 price;
        uint256 energyAmount;
        uint256 txIndex;
    }
    mapping(address => Transaction[]) public transactions;
    address LemPrice;
    uint256 public listCount;
    mapping(string => uint256) txnIndex;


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
        listings.push(
            Listing(
                _energyAmount,
                _price,
                msg.sender
            )
        );
       
        wattUserBalance[msg.sender] -= _energyAmount;
        wattTradingPool[msg.sender] += _energyAmount;
        listCount += 1;
        emit Trade("New Listing Created", msg.sender, _price, _energyAmount);
    }

    function cancelListing(uint256 index) external nonReentrant isPaused {
        require(index < listings.length, "Invalid index");
        require(index >= 0, "Invalid index");
        // Shift elements to the left starting from the index to be removed
        for (uint256 i = index; i < listings.length - 1; i++) {
            listings[i] = listings[i + 1];
        }

        wattUserBalance[msg.sender] += listings[listings.length - 1]
            .energyAmount;
        wattTradingPool[msg.sender] -= listings[listings.length - 1]
            .energyAmount;
        listCount -= 1; 
        // Remove the last element
        listings.pop();
    }

    // Buy energy
    function buyEnergy(
        address seller,
        uint256 index,
        address recipientMeter,
        string memory txnId
    ) public nonReentrant isPaused {
        require(index < listings.length, "Invalid index");
        require(index >= 0, "Invalid index");
        // send TRGY
        bool buySuccess = IERC20(TRGY).transferFrom(
            msg.sender,
            address(this),
            listings[index].price
        );
        if (!buySuccess) revert();

        // Add to pool
        wattTradingPool[seller] -= listings[index].energyAmount;
        trgPool[seller] += listings[index].price;
        ITRGYVault(TRGYVault).increaseTRGYTradingVol(
            listings[index].price
        );

        // Resister transaction
        txnIndex[txnId] = transactions[recipientMeter].length;
        transactions[recipientMeter].push(Transaction(
            "pending",
            recipientMeter,
            msg.sender,
            seller,
            listings[index].price,
            listings[index].energyAmount,
            transactions[recipientMeter].length
           ));


        listCount -= 1;

        // Destroy Listing
        // Shift elements to the left starting from the index to be removed
 
        for (uint256 i = index; i < listings.length - 1; i++) {
            listings[i] = listings[i + 1];
        }
        emit Trade(
            "Listing bought",
            msg.sender,
            listings[index].price,
            listings[index].energyAmount
        );
        // Remove the last element
        listings.pop();
    }

    // Cancle buy
    function cancelBuy(
        address seller,
        uint256 _price,
        uint256 _energyAmount
    ) external nonReentrant isPaused {
        // send TRGY
        IERC20(TRGY).approve(address(this), _price);
        bool cancelSuccess = IERC20(TRGY).transferFrom(
            address(this),
            msg.sender,
           _price
        );
        if (!cancelSuccess) revert();

        listings.push(
            Listing(
                _energyAmount,
                _price,
                seller
            )
        );
        listCount += 1;

        // Add to pool
        wattTradingPool[seller] += _energyAmount;
        trgPool[seller] -= _price;
        ITRGYVault(TRGYVault).decreaseTRGYTradingVol( _price);
        emit Trade(
            "Listing ",
            msg.sender,
            _price,
            _energyAmount
        );

    }

    function confirmTransaction(string memory txnId) external nonReentrant isPaused {
        uint256 index = txnIndex[txnId];
        IERC20(TRGY).approve(address(this), transactions[msg.sender][index].price);
        bool buySuccess = IERC20(TRGY).transferFrom(
            address(this),
            transactions[msg.sender][index].seller,
            transactions[msg.sender][index].price
        );
        if (!buySuccess) revert();
        transactions[msg.sender][index].status = "confirmed";
        wattUserBalance[transactions[msg.sender][index].buyer] += transactions[msg.sender][index].energyAmount;
        wattTradingVolume += transactions[msg.sender][index].energyAmount;
    }



    // Control functuons
    function setCount(uint256 _listCount) external nonReentrant onlyOwner {
        listCount = _listCount;
    }
    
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

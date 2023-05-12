// SPDX-License-Identifier: MIT
pragma solidity ^0.8.9;

import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "@openzeppelin/contracts-upgradeable/security/ReentrancyGuardUpgradeable.sol";
import "@openzeppelin/contracts-upgradeable/access/OwnableUpgradeable.sol";
import "@openzeppelin/contracts-upgradeable/proxy/utils/Initializable.sol";

import "./tokens/interfaces/ITwinERGY.sol";
import "./tokens/interfaces/IKwH.sol";
import "./tokens/interfaces/IDER.sol";
import "./oracles/interfaces/IFTMEUROracle.sol";
import "./libraries/WadRayMath.sol";




contract Vault is Initializable, ReentrancyGuardUpgradeable, OwnableUpgradeable {
    address TwinERGY;
    address KwH;
    address DER;
    address ftm;

    uint256 mintCap;
    uint256 burnCap;

    address FTMEUROracle;

    uint256 private constant MULTIPLIER = 1e4;

    address TwinergyTreasury;
    address[] public _blacklistedAddresses;

    mapping(address => uint256) lockedTokens;
    bool paused;

    
    mapping(address => uint256) public netMintUser;
    uint256 public netMintGlobal;
    uint256 totalBurnt;

    mapping(address => uint256) public userFTMBalance;

    uint256 public totalFTM;
    address[] public mintersAddresses;



    /**
    * Events
     */
     event Mint(
        address indexed _account,
        address indexed _TokenFrom,
        address indexed _TokenTo
    );
    event Deposit(
        address indexed _account,
        address indexed _token,
        uint256 _depositAmount,
        uint256 _mintAmount
    );
    event RemoveAddressFromBlacklist(address _address);



    function vault_init(
        address _TwinERGY,
        address _KwH,
        address _DER,
        address _ftm,
        uint256 _mintCap,
        uint256 _burnCap,
        address _TwinergyTreasury,
        address _FTMEUROracle

        ) external initializer {
        TwinERGY = _TwinERGY;
        KwH = _KwH;
        DER = _DER;
        FTMEUROracle = _FTMEUROracle;
        mintCap = _mintCap;
        burnCap = _burnCap;
        TwinergyTreasury = _TwinergyTreasury;
        ftm = _ftm;
        paused = false;
        __Ownable_init();
    }

    // Modifiers
    modifier isPaused {
        require(!paused, "All activities have been haulted");
        _;
    }

    // main funtions
    function mint(uint256 _depositAmount) external nonReentrant isPaused {
        blockBlacklistedAddresses();
        uint256 _depositAmountWithDecimal = _getDecimal(_depositAmount);

        require(
            IERC20(ftm).balanceOf(msg.sender) >=
                _depositAmountWithDecimal,
            "Insufficient balance"
        );

        
        // transfer FTM tokens from user wallet to vault contract
        bool transferSuccess = IERC20(ftm).transferFrom(
            msg.sender,
            TwinergyTreasury,
            _depositAmountWithDecimal
        );

        if (!transferSuccess) revert();

        userFTMBalance[msg.sender] += _depositAmountWithDecimal;

        totalFTM += _depositAmountWithDecimal;
        /**
         * if this is user's first mint, add to minters list
         */
        if (netMintUser[msg.sender] == 0) {
            mintersAddresses.push(msg.sender);
        }
        uint256 FTMEUR =  WadRayMath.wadDiv(IFTMEUROracle(FTMEUROracle).getFTMEUR(), MULTIPLIER);
        uint256 _mintAmount =_depositAmountWithDecimal * FTMEUR;

        ITwinERGY(TwinERGY).mint(msg.sender, _mintAmount);

        netMintUser[msg.sender] += _mintAmount;

        netMintGlobal += _mintAmount;

        emit Deposit(msg.sender, ftm, _depositAmount, _mintAmount);

    }

    // Control functuons
    function pauseTwinERGY() external nonReentrant onlyOwner{
       bool success = ITwinERGY(TwinERGY).pauseToken();
       if(!success) revert();
    }

    function unPauseTwinERGY() external nonReentrant onlyOwner{
       bool success = ITwinERGY(TwinERGY).unPauseToken();
       if(!success) revert();
    }

    function pauseKwH() external nonReentrant onlyOwner{
       bool success = IKwH(KwH).pauseToken();
       if(!success) revert();
    }

    function unPauseKwH() external nonReentrant onlyOwner{
       bool success = IKwH(KwH).unPauseToken();
       if(!success) revert();
    }

    function pauseDER() external nonReentrant onlyOwner{
       bool success = IDER(DER).pauseToken();
       if(!success) revert();
    }

    function unPauseDER() external nonReentrant onlyOwner{
       bool success = IDER(DER).unPauseToken();
       if(!success) revert();
    }

    function pauseVault() external nonReentrant onlyOwner returns(bool){
       paused = true;
       return true;
    }

    function unPauseVault() external nonReentrant onlyOwner returns(bool){
       paused = false;
       return false;
    }

    function setMintCap(uint256 _value) external nonReentrant onlyOwner {
         mintCap = _getDecimal(_value);
    }

    function setBurnCap(uint256 _value) external nonReentrant onlyOwner {
         burnCap = _getDecimal(_value);
    }

    function blacklistAddresse(address _add) external nonReentrant onlyOwner returns(bool) {
        _blacklistedAddresses.push(_add);
        return true;
    }

     /**
    * Remove from blacklist
     */
    function removeAddressFromBlacklist(address _address) external onlyOwner {
    
        bool isAddressBlacklisted = checkForBlacklistedAddress(_address);
        
        require(isAddressBlacklisted == true, "address is not a blacklisted address");

        uint256 index;

        for(uint256 i = 0; i < _blacklistedAddresses.length; i++){
            if(_blacklistedAddresses[i] == _address){
                index = i;
            }
        }

        _blacklistedAddresses[index] = _blacklistedAddresses[_blacklistedAddresses.length - 1];

        _blacklistedAddresses.pop();

        emit RemoveAddressFromBlacklist(_address);
    }

       /**
    * Check for blacklisted address
     */
    function checkForBlacklistedAddress(address _address) public view returns(bool) {
         for(uint256 i = 0; i < _blacklistedAddresses.length; i++){

            if(_blacklistedAddresses[i] == _address){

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
    

     // Utility functions
    function _getDecimal(uint256 amount) internal virtual returns (uint256) {
        uint256 decimalAmount;
        decimalAmount = amount * 1e18;
        return decimalAmount;
    }

}
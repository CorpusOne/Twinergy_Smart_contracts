// SPDX-License-Identifier: MIT
pragma solidity ^0.8.9;

import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "@openzeppelin/contracts-upgradeable/security/ReentrancyGuardUpgradeable.sol";
import "@openzeppelin/contracts-upgradeable/access/OwnableUpgradeable.sol";
import "@openzeppelin/contracts-upgradeable/proxy/utils/Initializable.sol";

import "./interfaces/ITreasury.sol";

contract FTMTreasury is ITreasury,  Initializable, ReentrancyGuardUpgradeable, OwnableUpgradeable {
     uint256 balance;
     address TRGY_vault;

     bool public paused;

     mapping(string => address) public currencies;


     // Events
    event Withdraw (
        address indexed _account,
        address indexed _token,
        uint256 _amount
    );

     function treasury_init(
        address _TRGY_vault,
        address _FTM
        ) external initializer {
        TRGY_vault = _TRGY_vault;
        currencies["FTM"] = _FTM;
        paused = false;
        __Ownable_init();
    }

    // Modifiers
    modifier isPaused {
        require(!paused, "All activities have been haulted");
        _;
    }
    modifier onlyVault {
        require(msg.sender == TRGY_vault, "You are not allowed !!");
        _;
     }

    // Withdraw
    function withdraw(address _to, uint256 _amount, string memory _currency) external isPaused nonReentrant onlyOwner {
          uint256 amtWithDecimal = _getDecimal(_amount);

          require(
            IERC20(currencies[_currency]).balanceOf(address(this)) >=
                amtWithDecimal,
            "Insufficient balance"
        );
         bool transferSuccess = IERC20(currencies[_currency]).transferFrom(address(this),_to, amtWithDecimal);

         if (!transferSuccess) revert();

         balance -= _amount;

         emit Withdraw(msg.sender, currencies[_currency], _amount);
    }

    // Repay 
    function repay(address _to, uint256 _amount, string memory _currency) external isPaused nonReentrant onlyVault {  
          uint256 amtWithDecimal = _getDecimal(_amount);

          require(
            IERC20(currencies[_currency]).balanceOf(address(this)) >=
                amtWithDecimal,
            "Insufficient balance"
        );
         bool transferSuccess = IERC20(currencies[_currency]).transferFrom(address(this), _to, amtWithDecimal);

         if (!transferSuccess) revert();

         balance -= _amount;

         emit Withdraw(msg.sender, currencies[_currency], _amount);
    }

    // View balance 
    function viewBalance() view external onlyOwner returns(uint256){
        return balance;
    }

    // Increase Balance
    function increaseBalance(uint256 _amount) external onlyVault {
        balance += _amount;
    }

    function pauseTreasury() external nonReentrant onlyOwner returns(bool){
       paused = true;
       return true;
    }

    function unPauseTreasury() external nonReentrant onlyOwner returns(bool){
       paused = false;
       return false;
    }

    function addCurrency(string memory _currency, address _token) external nonReentrant onlyOwner {
       currencies[_currency] = _token;
    }

    // Utility functions
    function _getDecimal(uint256 amount) internal virtual returns (uint256) {
        uint256 decimalAmount;
        decimalAmount = amount * 1e18;
        return decimalAmount;
    }
}
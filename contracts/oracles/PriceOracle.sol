// SPDX-License-Identifier: MIT
pragma solidity ^0.8.9;

import "@openzeppelin/contracts-upgradeable/security/ReentrancyGuardUpgradeable.sol";
import "@openzeppelin/contracts-upgradeable/access/OwnableUpgradeable.sol";
import "@openzeppelin/contracts-upgradeable/proxy/utils/Initializable.sol";

import "./interfaces/IPriceOracle.sol";

contract PriceOracle is IPriceOracle,  Initializable,  OwnableUpgradeable, ReentrancyGuardUpgradeable {

    uint256 FTMEUR;
    bool paused;
    mapping(address => uint256) public prices;

    function oracle_init() initializer external {
          paused = false;
        __Ownable_init();
    }


    // Modifiers
    modifier isPaused {
        require(!paused, "All activities have been haulted");
        _;
    }


    function setFTMEUR(uint256 _value) external onlyOwner isPaused nonReentrant{
        FTMEUR = _value;
    }

    function pauseOracle() external onlyOwner nonReentrant{
        paused = true;
    }

    function unPauseOracle() external onlyOwner nonReentrant{
       paused = false;
    }

    function getFTMEUR()  external view isPaused returns(uint256){
        return FTMEUR;
    }

    function setPrice(address user, uint256 _price)  external isPaused {
        prices[user] = _price;
    }

    function getPrice(address user)  external view isPaused returns(uint256){
        return prices[user];
    }
    
}
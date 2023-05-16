// SPDX-License-Identifier: MIT
pragma solidity ^0.8.9;

import "@openzeppelin/contracts/security/ReentrancyGuard.sol";
import "@openzeppelin/contracts/access/Ownable.sol";
import "@openzeppelin/contracts-upgradeable/proxy/utils/Initializable.sol";

import "./interfaces/IFTMEUROracle.sol";

contract FTMEUROracle is IFTMEUROracle,  Initializable,  Ownable, ReentrancyGuard {

    uint256 FTMEUR = 3534;
    bool paused;

    // function oracle_init() initializer external {}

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

    
    
}
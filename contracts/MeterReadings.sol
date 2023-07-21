// SPDX-License-Identifier: MIT
pragma solidity ^0.8.9;

import "@openzeppelin/contracts-upgradeable/security/ReentrancyGuardUpgradeable.sol";
import "@openzeppelin/contracts-upgradeable/access/OwnableUpgradeable.sol";
import "@openzeppelin/contracts-upgradeable/proxy/utils/Initializable.sol";

contract MeterReadings is
    Initializable,
    ReentrancyGuardUpgradeable,
    OwnableUpgradeable
{
    bool public paused;

    struct Reading {
        string timestamp;
        string inputReading;
        string outputReading;
    }
    mapping(address => Reading[]) public readings;
    mapping(address => uint) public counts;

    function init() external initializer {
        paused = false;
        __Ownable_init();
    }

    function registerReading(
        string memory _timestamp,
        string memory _inputReading,
        string memory _outputReading
    ) external {
        readings[msg.sender].push(
            Reading(_timestamp, _inputReading, _outputReading)
        );
        counts[msg.sender] += 1;
        // for (uint256 i = 0; i < _timestamp.length; i++) {
        //     readings[msg.sender].push(Reading(_timestamp[i], _reading[i]));
        //     counts[msg.sender] += 1;
        // }
    }

    function pause() external nonReentrant onlyOwner {
        paused = true;
    }

    function unPause() external nonReentrant onlyOwner {
        paused = false;
    }
}

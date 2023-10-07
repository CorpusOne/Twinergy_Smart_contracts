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
    struct TransactionReading {
        string timestamp;
        uint256 inputReading;
        uint256 outputReading;
    }
    mapping(address => TransactionReading) public transactionReadings;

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
    }

     function setTransactionReading(
        string memory _timestamp,
        uint256 _inputReading,
        uint256 _outputReading
    ) external {
            uint256 input = transactionReadings[msg.sender].inputReading + _inputReading;
            uint256 output = transactionReadings[msg.sender].outputReading + _outputReading;
            transactionReadings[msg.sender] = TransactionReading(_timestamp, input, output);
    }



    function pause() external nonReentrant onlyOwner {
        paused = true;
    }

    function unPause() external nonReentrant onlyOwner {
        paused = false;
    }
}

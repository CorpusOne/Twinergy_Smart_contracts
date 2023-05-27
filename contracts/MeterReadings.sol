// SPDX-License-Identifier: MIT

pragma solidity ^0.8.9;

import "@openzeppelin/contracts-upgradeable/security/ReentrancyGuardUpgradeable.sol";
import "@openzeppelin/contracts-upgradeable/access/OwnableUpgradeable.sol";
import "@openzeppelin/contracts-upgradeable/proxy/utils/Initializable.sol";

import "./interfaces/IMeterReadings.sol";

contract MeterReadings is IMeterReadings,  Initializable, ReentrancyGuardUpgradeable, OwnableUpgradeable{


    bool public paused;

    struct Reading {
        string timestamp;
        string reading;
    }
    mapping (address => bool) authorized;
    mapping (address => string) dwellinIds;
    mapping(address => Reading[]) readings;

    function oracle_init() external initializer {
        paused = false;
        __Ownable_init();
    }

    function registerReading(string memory _timestamp, string memory _reading) external {
        require(authorized[msg.sender] == true, "You are not authorised");
        Reading memory reading = Reading(_timestamp, _reading);
        readings[msg.sender].push(reading);
    }

    function authorizeMeter(address _meter, string memory _dwellinId) external  nonReentrant onlyOwner {
          authorized[_meter] = true;
          dwellinIds[_meter] = _dwellinId;
    }


    function pause() external nonReentrant onlyOwner {
        paused = true;
    }

    function unPause() external nonReentrant onlyOwner {
        paused = false;
    }
}
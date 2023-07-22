// SPDX-License-Identifier: MIT
pragma solidity ^0.8.9;
import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "@openzeppelin/contracts-upgradeable/security/ReentrancyGuardUpgradeable.sol";
import "@openzeppelin/contracts-upgradeable/access/OwnableUpgradeable.sol";
import "@openzeppelin/contracts-upgradeable/proxy/utils/Initializable.sol";

import "./interfaces/IGasStation.sol";

contract GasStation is
    Initializable,
    IGasStation,
    ReentrancyGuardUpgradeable,
    OwnableUpgradeable
{
    mapping(address => address[]) meters;
    mapping(address => address) users;

    function station_init() external initializer {
        __Ownable_init();
    }

    function _addMeter(address _meter) internal nonReentrant {
        users[_meter] = msg.sender;
        meters[msg.sender].push(_meter);
    }

    function getMeters() external view returns (address[] memory) {
        return meters[msg.sender];
    }

    function getUserAddress(address _meter) external view returns (address) {
        return users[_meter];
    }

    function fundMeters(
        address[] memory _meters
    ) external payable nonReentrant {
        require(
            payable(msg.sender).balance >= msg.value,
            "Insufficient balance"
        );

        uint256 amount_per_meter = msg.value / _meters.length;

        for (uint256 i = 0; i < _meters.length; i++) {
            _addMeter(_meters[i]);
            (bool success, ) = _meters[i].call{value: amount_per_meter}("");
            require(success, "Ether transaction failed");
        }
    }
}

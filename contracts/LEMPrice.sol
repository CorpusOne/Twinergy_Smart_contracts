// SPDX-License-Identifier: MIT
pragma solidity ^0.8.9;

import "@openzeppelin/contracts-upgradeable/security/ReentrancyGuardUpgradeable.sol";
import "@openzeppelin/contracts-upgradeable/access/OwnableUpgradeable.sol";
import "@openzeppelin/contracts-upgradeable/proxy/utils/Initializable.sol";

import "./interfaces/ILEMPrice.sol";

contract LEMPrice is
    Initializable,
    ILEMPrice,
    ReentrancyGuardUpgradeable,
    OwnableUpgradeable
{
    bool public paused;

    struct Price {
        string HourIndex;
        string Bristol;
        string Hagedorn;
        string Benetutti;
        string timestamp;
    }
    uint public count;

    mapping(string => Price[]) public prices;

    function init() external initializer {
        paused = false;
        __Ownable_init();
    }

    function registerPrices(
        string[] calldata _hourindex,
        string[] calldata _hagedorn,
        string[] calldata _bristol,
        string[] calldata _benetutti,
        string[] calldata _timestamp
    ) external {
        for (uint i = 0; i < _hourindex.length; i++) {
            prices[_timestamp[i]].push(
                Price(
                    _hourindex[i],
                    _bristol[i],
                    _hagedorn[i],
                    _benetutti[i],
                    _timestamp[i]
                )
            );
            count += 1;
        }
    }

    function getPrice(
        string calldata _timestamp,
        string calldata _location
    ) external view returns(uint256 price) {
        Price memory _price = prices[_timestamp][prices[_timestamp].length -1];
        if(keccak256(abi.encodePacked(_location)) == keccak256(abi.encodePacked("Hagedorn"))){
            price = convertStringToUint(_price.Hagedorn);
            return price;
        }

         if(keccak256(abi.encodePacked(_location)) == keccak256(abi.encodePacked("Bristol"))){
            price = convertStringToUint(_price.Bristol);
            return price;
        }

         if(keccak256(abi.encodePacked(_location)) == keccak256(abi.encodePacked("Benetutti"))){
            price = convertStringToUint(_price.Benetutti);
            return price;
        }
    }

    function pause() external nonReentrant onlyOwner {
        paused = true;
    }

    function unPause() external nonReentrant onlyOwner {
        paused = false;
    }

    function convertStringToUint(
        string memory _str
    ) internal pure returns (uint256) {
        bytes32 result = keccak256(abi.encodePacked(_str));
        uint256 convertedUint = uint256(result);
        return convertedUint;
    }
}

// SPDX-License-Identifier: MIT
pragma solidity ^0.8.9;

contract UUID {
  function generateID(uint256 randomNumber, address userAddress) public pure returns (string memory) {
        // Concatenate the random number and user address
        string memory concatenatedString = string(abi.encodePacked(randomNumber, userAddress));

        // Hash the concatenated string using Keccak-256
        bytes32 hash = keccak256(bytes(concatenatedString));

        // Convert the hash to a string
        string memory uniqueID = toHexString(hash);

        return uniqueID;
    }

    function toHexString(bytes32 hash) private pure returns (string memory) {
        bytes memory hexString = new bytes(64);
        for (uint256 i = 0; i < 32; i++) {
            uint8 value = uint8(hash[i]);
            hexString[i * 2] = toHexChar(value / 16);
            hexString[(i * 2) + 1] = toHexChar(value % 16);
        }
        return string(hexString);
    }

    function toHexChar(uint8 value) private pure returns (bytes1) {
        if (value < 10) {
            return bytes1(value + 48); // 0-9
        } else {
            return bytes1(value + 87); // a-f
        }
    }
}
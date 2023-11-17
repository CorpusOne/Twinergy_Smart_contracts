// SPDX-License-Identifier: MIT
pragma solidity ^0.8.9;

contract UUID {
       function generateUUID() internal view returns (bytes16) {
        bytes16 uuid = bytes16(uint128(uint256(keccak256(abi.encodePacked(block.timestamp, block.difficulty)))));
        return uuid;
    }
}
// SPDX-License-Identifier: MIT
pragma solidity ^0.8.9;

interface ILEMPrice {
     function getPrice(string calldata _timestamp, string calldata _location ) external view returns(uint256 price) ;
}

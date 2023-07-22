// SPDX-License-Identifier: MIT
pragma solidity ^0.8.9;

interface IGasStation {
    function getUserAddress(address _user) external returns (address);
}

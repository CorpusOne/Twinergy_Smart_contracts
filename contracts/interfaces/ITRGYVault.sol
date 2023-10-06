// SPDX-License-Identifier: MIT
pragma solidity ^0.8.9;

interface ITRGYVault {
    function increaseTRGYTradingVol(uint256 amount) external;
    function decreaseTRGYTradingVol(uint256 amount) external;
}
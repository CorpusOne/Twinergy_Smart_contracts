// SPDX-License-Identifier: MIT
pragma solidity ^0.8.9;

interface ITreasury {
    function repay(address _to, uint256 _amount, string memory _currency) external;
    function increaseBalance(uint256 _amount) external;
}
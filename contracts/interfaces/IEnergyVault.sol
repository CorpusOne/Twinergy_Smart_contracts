// SPDX-License-Identifier:MIT
pragma solidity ^0.8.9;

interface IEnergyVault {
    function createListing(uint256 _energyAmount, uint256 _price, address user) external;
}

// SPDX-License-Identifier:MIT
pragma solidity ^0.8.9;

interface IEnergyVault {
    function addTRGYPool(uint256 _amount, address _user) external;

    function deductTRGYPool(uint256 _amount, address _user) external;

    function addWATTPool(uint256 _amount, address _user) external;

    function deductWATTPool(uint256 _amount, address _user) external;

    function addWATTUserBalance(address _user, uint256 _amount) external;

    function deductWATTUserBalance(address _user, uint256 _amount) external;

    function withdrawTRGY(address _user, address recipient, uint256 _amount) external;
    
    function increaseWATTTradingVolume(uint256 _amount) external;
}

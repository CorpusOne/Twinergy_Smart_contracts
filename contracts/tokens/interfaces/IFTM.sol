// SPDX-License-Identifier: MIT
pragma solidity ^0.8.9;

interface FTMInterface {

    function mint(address _address, uint256 _amount) external returns(bool);

  
    function burn(address _address, uint256 _amount) external returns(bool);
}

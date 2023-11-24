// SPDX-License-Identifier: MIT
pragma solidity ^0.8.9;

/**
 * @dev Interface of the Tokens to be used by 
 */
interface IWATT {
    /**
     * @dev Amount of Tokens to be minted for a user
     */
    function mint(address _address, uint256 _amount) external returns (bool);

    /**
     * @dev Amount of Tokens to be burned after swap/repay functions
     */
    function burn(address _address, uint256 _amount) external returns (bool);
   
}

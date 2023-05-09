// SPDX-License-Identifier: MIT
pragma solidity ^0.8.9;

/**
 * @dev Interface of the Tokens to be used by 
 */
interface ITwinERGY {
    /**
     * @dev Amount of Tokens to be minted for a user
     */
    function mint(address _address, uint256 _amount) external returns (bool);

    /**
     * @dev Amount of Tokens to be burned after swap/repay functions
     */
    function burn(address _address, uint256 _amount) external returns (bool);

   /**
     * @dev Amount of a particular Tokens minted by Vault contract for a user
     */
    function getUserMintValue(address _address) external returns (uint256);

    /**
     * @dev Global amount of a particular Tokens minted by Vault contract for all users
     */
    function getGlobalMint() external returns (uint256);

    function lockToken(address _user, uint256 _amount) external returns(bool);

    function unLockToken(address to, uint256 _amount) external returns(bool);
}

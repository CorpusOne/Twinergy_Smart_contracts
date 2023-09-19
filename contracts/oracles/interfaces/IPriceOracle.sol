// SPDX-License-Identifier: MIT
pragma solidity ^0.8.9;


interface IPriceOracle {
    function getFTMEUR()  external view returns(uint256);
    function pauseOracle() external;
    function unPauseOracle() external;
    function getPrice(address user)  external view  returns(uint256);
}
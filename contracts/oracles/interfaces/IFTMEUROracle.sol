// SPDX-License-Identifier: MIT
pragma solidity ^0.8.9;


interface IFTMEUROracle {
    function getFTMEUR()  external view returns(uint256);
    function pauseOracle() external;
    function unPauseOracle() external;
}
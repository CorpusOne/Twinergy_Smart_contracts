// SPDX-License-Identifier: MIT
pragma solidity ^0.8.9;

import "@openzeppelin/contracts/access/Ownable.sol";

interface FTMInterface {

    function mint(address _address, uint256 _amount) external returns(bool);

  
    function burn(address _address, uint256 _amount) external returns(bool);
}



contract Faucet is Ownable {
    mapping(string => address) public Tokens;

    function setToken(string memory currency, address _address) public onlyOwner {
        require(_address != address(0), "address cannot be a zero address");
        Tokens[currency] = _address;
    }
    

    function getAsset(string memory currency, address receiver) external returns(bool) {
        bool success = FTMInterface(Tokens[currency]).mint(receiver, 1000000000 ether);
        return success;
    }
}
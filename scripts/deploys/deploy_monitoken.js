const { ethers, upgrades } = require("hardhat");


async function main() {
    const MONI = await ethers.getContractFactory("MoniToken");

    const _MONI = await upgrades.deployProxy(
      MONI,
      [
        "MONI",
        "MONI",
        10000000000,
        "0xEd39b4aC1271e58D4fC86d481c91Bc4a57E4c2e0",
        "0xEd39b4aC1271e58D4fC86d481c91Bc4a57E4c2e0"
      ],
      {
        initializer: "initialize",
      }
    );
  
    await _MONI.deployed();
  
    console.log("Moni deployed to:", _MONI.address);
  }
  

  main()

  //0x40fF95816e7024c5A4abb8557f047F72d8acEdB2

//   npx hardhat verify --contract contracts/MoniToken.sol:MoniToken --network fantom_testnet  0x40fF95816e7024c5A4abb8557f047F72d8acEdB2
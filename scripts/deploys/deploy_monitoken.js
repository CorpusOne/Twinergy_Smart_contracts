const { ethers, upgrades } = require("hardhat");


async function main() {
    const MONI = await ethers.getContractFactory("MoniToken");

    const _MONI = await upgrades.deployProxy(
      MONI,
      [
        "MONI Token",
        "MONI",
        5000000000,
        "0x12AeAc64bd7E2D1e3b6904059D5759fd015d0a0F",
        "0xb6B8D15ebcbe80e9cDa2AFfcBb4505c3711C4795"
      ],
      {
        initializer: "initialize",
      }
    );
  
    await _MONI.deployed();
  
    console.log("Moni deployed to:", _MONI.address);
  }
  

  main()

//   0x003AbFE44D43d2b8e7229652A73c79E9B6d3d5cc
//   npx hardhat verify --contract contracts/MoniToken.sol:MoniToken --network fantom_mainnet  0x003AbFE44D43d2b8e7229652A73c79E9B6d3d5cc
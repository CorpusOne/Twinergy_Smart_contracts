const { ethers, upgrades } = require("hardhat");

// Current Address of the Vault
const currentMONIAddress = "0x003AbFE44D43d2b8e7229652A73c79E9B6d3d5cc";

async function main() {
  const upgradedMONI = await ethers.getContractFactory("MoniToken");

  const MONI = await upgrades.upgradeProxy(
    currentMONIAddress,
    upgradedMONI
  );

  console.log("MONI Token upgraded", MONI.address);
}

main();

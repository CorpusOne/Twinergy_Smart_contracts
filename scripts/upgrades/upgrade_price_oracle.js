const { ethers, upgrades } = require("hardhat");

// Current Address of the Price Oracle 
const currentOracleAddress = "0xfE16f3b2eDEDc90809c03969E912687dB3681F03";

async function main() {
  const upgradedOracle = await ethers.getContractFactory("PriceOracle");

  const oracle = await upgrades.upgradeProxy(currentOracleAddress, upgradedOracle);

  console.log("Price Oracle upgraded", oracle.address);
}

main();
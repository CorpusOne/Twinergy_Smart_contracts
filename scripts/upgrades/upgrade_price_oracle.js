const { ethers, upgrades } = require("hardhat");

// Current Address of the Price Oracle 
const currentOracleAddress = "0x40e1daE502f52d54909479c06e54a363BeaD976c";

async function main() {
  const upgradedOracle = await ethers.getContractFactory("PriceOracle");

  const oracle = await upgrades.upgradeProxy(currentOracleAddress, upgradedOracle);

  console.log("Price Oracle upgraded", oracle.address);
}

main();
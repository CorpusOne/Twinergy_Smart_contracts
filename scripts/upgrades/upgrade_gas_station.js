const { ethers, upgrades } = require("hardhat");

// Current Address of the Vault 
const currentStationAddress = "0xE49572E6F09671A308c87Ca3f0A4D119c4Ed1558";

async function main() {
  const upgradedStation = await ethers.getContractFactory("GasStation");

  const station = await upgrades.upgradeProxy(currentStationAddress, upgradedStation);

  console.log("Gas Station upgraded", station.address);
}

main();
const { ethers, upgrades } = require("hardhat");

// Current Address of the Vault 
const currentStationAddress = "0x3523df931907E94c7d27EA69bc660a5CbB743eB2";

async function main() {
  const upgradedStation = await ethers.getContractFactory("GasStation");

  const station = await upgrades.upgradeProxy(currentStationAddress, upgradedStation);

  console.log("Gas Station upgraded", station.address);
}

main();
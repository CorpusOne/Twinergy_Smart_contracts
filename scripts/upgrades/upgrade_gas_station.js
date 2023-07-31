const { ethers, upgrades } = require("hardhat");

// Current Address of the Vault
const currentStationAddress = "0x3f7D91cB5D745b3d7FFaB1BFf8fe352be53C217F";

async function main() {
  const upgradedStation = await ethers.getContractFactory("GasStation");

  const station = await upgrades.upgradeProxy(
    currentStationAddress,
    upgradedStation
  );

  console.log("Gas Station upgraded", station.address);
}

main();

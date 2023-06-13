const { ethers, upgrades } = require("hardhat");

// Current Address of the Price Oracle 
const currentOracleAddress = "0x270507721fe82D685F58529CB5EB93a0a8f0183d";

async function main() {
  const upgradedMeterReadings = await ethers.getContractFactory("MeterReadings");

  const meterReadings = await upgrades.upgradeProxy(currentOracleAddress, upgradedMeterReadings);

  console.log("Meter Reading contract upgraded", meterReadings.address);
}

main();

const { ethers, upgrades } = require("hardhat");

// Current Address of the Price Oracle 
const currentOracleAddress = "0x40e1daE502f52d54909479c06e54a363BeaD976c";

async function main() {
  const upgradedMeterReadings = await ethers.getContractFactory("MeterReadings");

  const meterReadings = await upgrades.upgradeProxy(currentOracleAddress, upgradedMeterReadings);

  console.log("Meter Reading contract upgraded", meterReadings.address);
}

main();
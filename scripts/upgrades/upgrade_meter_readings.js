const { ethers, upgrades } = require("hardhat");

// Current Address of the Price Oracle
const currentOracleAddress = "0x36a371330b16Ec5156eD8E6a70f6B9c3B4408E3A";

async function main() {
  const upgradedMeterReadings = await ethers.getContractFactory(
    "MeterReadings"
  );

  const meterReadings = await upgrades.upgradeProxy(
    currentOracleAddress,
    upgradedMeterReadings
  );

  console.log("Meter Reading contract upgraded", meterReadings.address);
}

main();

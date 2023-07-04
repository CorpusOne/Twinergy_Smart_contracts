const { ethers, upgrades } = require("hardhat");

// Current Address of the Price Oracle
const currentOracleAddress = "0x82E1C2496fb6F2c41c514cc67eFc9D828dBbf797";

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

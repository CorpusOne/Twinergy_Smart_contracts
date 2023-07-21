const { ethers, upgrades } = require("hardhat");

// Current Address of the Price Oracle
const currentOracleAddress = "0x81a2a881929B5d132226b36d2c24d4FE87549c4A";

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

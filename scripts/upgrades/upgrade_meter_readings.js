const { ethers, upgrades } = require("hardhat");

// Current Address of the Price Oracle
const currentOracleAddress = "0x1C35b3150C68C45D78684e8A41F271ee9A401E5d";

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

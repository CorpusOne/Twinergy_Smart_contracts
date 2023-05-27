const { ethers, upgrades } = require("hardhat");


async function main() {
  const MeterReadings = await ethers.getContractFactory("MeterReadings");

  const meterReadings = await upgrades.deployProxy(
    MeterReadings,
    [],
    {
      initializer: "oracle_init",
    }
  );

  await meterReadings.deployed();

  console.log("Meter Reading contract deployed to:", meterReadings.address);


}

main();
const { ethers, upgrades } = require("hardhat");


async function main() {
  const GasStation = await ethers.getContractFactory("GasStation");

  const gasStation = await upgrades.deployProxy(
    GasStation,
    [],
    {
      initializer: "station_init",
    }
  );

  await gasStation.deployed();

  console.log("Gas Station deployed to:", gasStation.address);


}

main();
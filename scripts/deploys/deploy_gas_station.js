const { ethers, upgrades } = require("hardhat");


async function main() {
  const GasStation = await ethers.getContractFactory("GasStation");

  const gasStation = await upgrades.deployProxy(
    GasStation,
    ["0x3523df931907E94c7d27EA69bc660a5CbB743eB2"],
    {
      initializer: "station_init",
    }
  );

  await gasStation.deployed();

  console.log("Gas Station deployed to:", gasStation.address);


}

main();
const { ethers, upgrades } = require("hardhat");

async function main() {
  const LemPrice = await ethers.getContractFactory("LEMPrice");

  const lemPrice = await upgrades.deployProxy(LemPrice, [], {
    initializer: "station_init",
  });

  await lemPrice.deployed();

  console.log("LEM Price deployed to:", lemPrice.address);
}

main();

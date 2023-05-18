const { ethers, upgrades } = require("hardhat");


async function main() {
  const PriceOracle = await ethers.getContractFactory("PriceOracle");

  const priceOracle = await upgrades.deployProxy(
    PriceOracle,
    [],
    {
      initializer: "oracle_init",
    }
  );

  await priceOracle.deployed();

  console.log("Price Oracle deployed to:", priceOracle.address);


}

main();
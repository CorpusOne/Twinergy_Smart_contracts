const { ethers, upgrades } = require("hardhat");


async function main() {
  const WATT = await ethers.getContractFactory("WATT");
  console.log(`deploying WATT token`);

  const wattToken = await WATT.deploy();

  await wattToken.deployed();

  console.log(`WATT token is deployed at ${wattToken.address}`);
  return wattToken.address;
}

main()

// 0x551A63850c0c27Cb6ba32cE0511A7477eaaf744B
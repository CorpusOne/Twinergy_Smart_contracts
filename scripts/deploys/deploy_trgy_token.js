const { ethers, upgrades } = require("hardhat");


async function main() {
  const TRGY = await ethers.getContractFactory("TRGY");
  console.log(`deploying TRGY token`);

  const TWtoken = await TRGY.deploy();

  await TWtoken.deployed();
  
  console.log(`TRGY token is deployed at ${TWtoken.address}`);
  return TWtoken.address;
}

main()
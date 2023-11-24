const { ethers, upgrades } = require("hardhat");


async function main() {
  const DRR = await ethers.getContractFactory("DRR");
  console.log(`deploying DRR token`);

  const drrToken = await DRR.deploy();

  await drrToken.deployed();

  console.log(`DRR token is deployed at ${drrToken.address}`);
  return drrToken.address;
}

main()

// 0x4c7dA27A8b584C7739603ca994da02C0ec47Fa7C
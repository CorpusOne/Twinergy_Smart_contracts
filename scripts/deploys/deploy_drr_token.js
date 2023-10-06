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
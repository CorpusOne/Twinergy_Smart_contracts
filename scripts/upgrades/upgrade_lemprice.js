const { ethers, upgrades } = require("hardhat");

// Current Address of the Vault
const currentLemPriceAddress = "0x8cF5d734faF4b044558b73b2E4b19D5F126f1808";

async function main() {
  const upgradedLemPrice = await ethers.getContractFactory("LEMPrice");

  const lemPrice = await upgrades.upgradeProxy(
    currentLemPriceAddress,
    upgradedLemPrice
  );

  console.log("LEM Price contract upgraded", lemPrice.address);
}

main();

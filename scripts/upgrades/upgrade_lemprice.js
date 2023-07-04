const { ethers, upgrades } = require("hardhat");

// Current Address of the Vault
const currentLemPriceAddress = "0xE49572E6F09671A308c87Ca3f0A4D119c4Ed1558";

async function main() {
  const upgradedLemPrice = await ethers.getContractFactory("LEMPrice");

  const lemPrice = await upgrades.upgradeProxy(
    currentStationAddress,
    upgradedLemPrice
  );

  console.log("LEM Price contract upgraded", lemPrice.address);
}

main();

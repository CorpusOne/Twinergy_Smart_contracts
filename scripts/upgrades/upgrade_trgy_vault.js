const { ethers, upgrades } = require("hardhat");

// Current Address of the Vault 
const currentVaultAddress = "0x5097221069c453B84ba83E11Df99e9d0Bf315016";

async function main() {
  const upgradedVault = await ethers.getContractFactory("TRGY_Vault");

  const vault = await upgrades.upgradeProxy(currentVaultAddress, upgradedVault);

  console.log("TRGY Vault upgraded", vault.address);
}

main();
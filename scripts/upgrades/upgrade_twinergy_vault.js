const { ethers, upgrades } = require("hardhat");

// Current Address of the Vault 
const currentVaultAddress = "0x7cCf60A7EAaeA66b82B399cCa9650caC15c04DaF";

async function main() {
  const upgradedVault = await ethers.getContractFactory("TRGY_Vault");

  const vault = await upgrades.upgradeProxy(currentVaultAddress, upgradedVault);

  console.log("TRGY Vault upgraded", vault.address);
}

main();
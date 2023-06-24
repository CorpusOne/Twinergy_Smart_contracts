const { ethers, upgrades } = require("hardhat");

// Current Address of the Vault 
const currentVaultAddress = "0x1149c5E52FA9606bBdD4CbFe2a3B8e56bC37eABE";

async function main() {
  const upgradedVault = await ethers.getContractFactory("Energy_Vault");

  const vault = await upgrades.upgradeProxy(currentVaultAddress, upgradedVault);

  console.log("Energy Vault upgraded", vault.address);
}

main();
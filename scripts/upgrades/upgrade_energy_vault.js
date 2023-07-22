const { ethers, upgrades } = require("hardhat");

// Current Address of the Vault
const currentVaultAddress = "0xE631133ba19b0Fb0a9a5561269ec72C1D350edaf";

async function main() {
  const upgradedVault = await ethers.getContractFactory("Energy_Vault");

  const vault = await upgrades.upgradeProxy(currentVaultAddress, upgradedVault);

  console.log("Energy Vault upgraded", vault.address);
}

main();

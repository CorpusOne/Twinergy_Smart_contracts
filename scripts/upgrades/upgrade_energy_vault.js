const { ethers, upgrades } = require("hardhat");

// Current Address of the Vault
const currentVaultAddress = "0x1204a7149814f7DF24d09195174407fd7400bC8a";

async function main() {
  const upgradedVault = await ethers.getContractFactory("Energy_Vault");

  const vault = await upgrades.upgradeProxy(currentVaultAddress, upgradedVault);

  console.log("Energy Vault upgraded", vault.address);
}

main();

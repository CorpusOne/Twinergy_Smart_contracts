const { ethers, upgrades } = require("hardhat");

// Current Address of the Vault
const currentVaultAddress = "0x4c37E37606E86c2AFcC864B104cB623f4a747912";

async function main() {
  const upgradedVault = await ethers.getContractFactory("Energy_Vault");

  const vault = await upgrades.upgradeProxy(currentVaultAddress, upgradedVault);

  console.log("Energy Vault upgraded", vault.address);
}

main();

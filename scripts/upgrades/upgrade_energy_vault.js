const { ethers, upgrades } = require("hardhat");

// Current Address of the Vault
const currentVaultAddress = "0x07Df53477FE920F847Ce46128AEdd4514762Aaa3";

async function main() {
  const upgradedVault = await ethers.getContractFactory("Energy_Vault");

  const vault = await upgrades.upgradeProxy(currentVaultAddress, upgradedVault);

  console.log("Energy Vault upgraded", vault.address);
}

main();

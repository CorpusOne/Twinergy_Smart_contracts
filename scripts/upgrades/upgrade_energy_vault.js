const { ethers, upgrades } = require("hardhat");

// Current Address of the Vault
const currentVaultAddress = "0xEfC4e9f8Bd7Cb03D998759f93266bE40D447AB8D";

async function main() {
  const upgradedVault = await ethers.getContractFactory("Energy_Vault");

  const vault = await upgrades.upgradeProxy(currentVaultAddress, upgradedVault);

  console.log("Energy Vault upgraded", vault.address);
}

main();

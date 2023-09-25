const { ethers, upgrades } = require("hardhat");

// Current Address of the Vault
const currentVaultAddress = "0x736A76D6862324796b907F756B470C1Cad8a7C07";

async function main() {
  const upgradedVault = await ethers.getContractFactory("Energy_Vault");

  const vault = await upgrades.upgradeProxy(currentVaultAddress, upgradedVault);

  console.log("Energy Vault upgraded", vault.address);
}

main();

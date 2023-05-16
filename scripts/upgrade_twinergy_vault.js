const { ethers, upgrades } = require("hardhat");

// Current Address of the Vault 
const currentVaultAddress = "0x40e1daE502f52d54909479c06e54a363BeaD976c";

async function main() {
  const upgradedVault = await ethers.getContractFactory("TwinERGY_Vault");

  const vault = await upgrades.upgradeProxy(currentVaultAddress, upgradedVault);

  console.log("TwinERGY Vault upgraded", vault.address);
}

main();
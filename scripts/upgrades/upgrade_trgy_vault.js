const { ethers, upgrades } = require("hardhat");

// Current Address of the Vault 
const currentVaultAddress = "0x80e565c8B44DB95c52e5AA1c837EA68C5179fF7f";

async function main() {
  const upgradedVault = await ethers.getContractFactory("TRGY_Vault");

  const vault = await upgrades.upgradeProxy(currentVaultAddress, upgradedVault);

  console.log("TRGY Vault upgraded", vault.address);
}

main();
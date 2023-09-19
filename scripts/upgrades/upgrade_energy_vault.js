const { ethers, upgrades } = require("hardhat");

// Current Address of the Vault
// const currentVaultAddress = "0xA07a624d36eD5DB5e7BDA299862D126BaDa148c9";
const currentVaultAddress = "0xD69D672dEe7702684F6505f7d04Af659512B7Cec";

async function main() {
  const upgradedVault = await ethers.getContractFactory("Energy_Vault");

  const vault = await upgrades.upgradeProxy(currentVaultAddress, upgradedVault);

  console.log("Energy Vault upgraded", vault.address);
}

main();

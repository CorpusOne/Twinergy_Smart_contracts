const { ethers, upgrades } = require("hardhat");

let tokens = {
  WATT: null,
  DRR: null,
};


async function setVaultAddress(_name, _vaultAddress) {
  const token = await hre.ethers.getContractAt(`${_name}`, tokens[_name]);

  const txn = await token.addVaultAddress(_vaultAddress);

  console.log(`Set Vault address on ${_name}:`, txn.hash);
}

async function main() {
  const Energy_Vault = await ethers.getContractFactory("Energy_Vault");
  console.log("deploying Energy Vault");

  
  // deploy tokens and oracle contracts
  const WATT = "0x15a27768BD762F5F279975eC08F2C0FDA2c1BD8c";
  const DRR = "0xff66C6fff0f7cAf9F003c1e2C6adc01433BE1313";

  tokens.WATT = WATT;
  tokens.DRR = DRR;


  const vault = await upgrades.deployProxy(
    Energy_Vault,
    [WATT, DRR, "0x3f7D91cB5D745b3d7FFaB1BFf8fe352be53C217F"],
    {
      initializer: "vault_init",
    }
  );

  await vault.deployed();

  // Set TRGY address
  await vault.setTRGY("0x4df7Dc34b4aF0CD7D04D25a5f0C8ea4cb6B31816")
  // Set TRG vault address
  await vault.setTRGYVault("0x5097221069c453B84ba83E11Df99e9d0Bf315016")
  // Set price Oracle
  // await vault.addPriceOracle("0xfE16f3b2eDEDc90809c03969E912687dB3681F03")
  // Set LEMPrice Oracle
  // await vault.addLEMPriceOracle("0x8cF5d734faF4b044558b73b2E4b19D5F126f1808")

  console.log("Energy Vault deployed to:", vault.address);

  await setVaultAddress("WATT", vault.address);
  await setVaultAddress("DRR", vault.address);
}

main();

// 0x5c6350B7857B4a60Bd0B7ADB04c2d2Cb808EaA09

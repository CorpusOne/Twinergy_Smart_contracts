const { ethers, upgrades } = require("hardhat");

let tokens = {
  WATT: null,
  DRR: null,
};

// Deploy WATT token
async function deployWATT() {
  const WATT = await ethers.getContractFactory("WATT");
  console.log(`deploying WATT token`);

  const wattToken = await WATT.deploy();

  await wattToken.deployed();

  console.log(`WATT token is deployed at ${wattToken.address}`);
  tokens.WATT = wattToken.address;
  return wattToken.address;
}

// Deploy DRR token
async function deployDRR() {
  const DRR = await ethers.getContractFactory("DRR");
  console.log(`deploying DRR token`);

  const drrToken = await DRR.deploy();

  await drrToken.deployed();

  console.log(`DRR token is deployed at ${drrToken.address}`);
  tokens.DRR = drrToken.address;
  return drrToken.address;
}

async function setVaultAddress(_name, _vaultAddress) {
  const token = await hre.ethers.getContractAt(`${_name}`, tokens[_name]);

  const txn = await token.addVaultAddress(_vaultAddress);

  console.log(`Set Vault address on ${_name}:`, txn.hash);
}

async function main() {
  const Energy_Vault = await ethers.getContractFactory("Energy_Vault");
  console.log("deploying Energy Vault");
  // deploy tokens and oracle contracts
  const WATT = await deployWATT();
  const DRR = await deployDRR();

  const vault = await upgrades.deployProxy(
    Energy_Vault,
    [WATT, DRR, "0x3f7D91cB5D745b3d7FFaB1BFf8fe352be53C217F"],
    {
      initializer: "vault_init",
    }
  );

  await vault.deployed();

  // Set TRGY address
  await vault.setTRGY("0x1255b5f197b574Ba9783A08C4c0360DDC9bA4d0C")
  // Set TRG vault address
  await vault.setTRGYVault("0x80e565c8B44DB95c52e5AA1c837EA68C5179fF7f")
  // Set price Oracle
  await vault.addPriceOracle("0xfE16f3b2eDEDc90809c03969E912687dB3681F03")
  // Set LEMPrice Oracle
  await vault.addLEMPriceOracle("0x8cF5d734faF4b044558b73b2E4b19D5F126f1808")

  console.log("Energy Vault deployed to:", vault.address);

  await setVaultAddress("WATT", vault.address);
  await setVaultAddress("DRR", vault.address);
}

main();

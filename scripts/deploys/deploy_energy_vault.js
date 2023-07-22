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
    [WATT, DRR, "0xE49572E6F09671A308c87Ca3f0A4D119c4Ed1558"],
    {
      initializer: "vault_init",
    }
  );

  await vault.deployed();

  console.log("Energy Vault deployed to:", vault.address);

  await setVaultAddress("WATT", vault.address);
  await setVaultAddress("DRR", vault.address);
}

main();

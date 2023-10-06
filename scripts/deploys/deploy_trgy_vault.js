const { ethers, upgrades } = require("hardhat");

let tokens = {
  TRGY: null,
};

async function deployTreasury(FTM) {
  const Treasury = await ethers.getContractFactory("Treasury");
  console.log("deploying Treasury");

  const treasury = await upgrades.deployProxy(
    Treasury,
    [FTM],
    {
      initializer: "treasury_init",
    }
  );

  await treasury.deployed();

  console.log(`Treasury is deployed at ${treasury.address}`);
  return treasury.address;
}

async function setVaultAddressToTreasury(_treasury, _vaultAddress) {
  const treasury = await hre.ethers.getContractAt("Treasury", _treasury);

  const txn = await treasury.addTRGYVault(_vaultAddress);

  console.log(`Set Vault address on Treasury:`, txn.hash);
}


async function setVaultAddress(_name, _vaultAddress) {
  const token = await hre.ethers.getContractAt(`${_name}`, tokens[_name]);

  const txn = await token.addVaultAddress(_vaultAddress);

  console.log(`Set Vault address on ${_name}:`, txn.hash);
}



async function main() {
  const Vault = await ethers.getContractFactory("TRGY_Vault");
  console.log("deploying TRGY Vault");

  const mintCap = 2000;
  const burnCap = 2000;
  const FTM = "0xDd049be3A71a94B14e9Ee03534C33E6B0f8CF96a"
  const treasury = await deployTreasury(FTM)

  // deploy tokens and oracle contracts
  const TRGY = "0x1255b5f197b574Ba9783A08C4c0360DDC9bA4d0C";
  tokens.TRGY = TRGY;

  const vault = await upgrades.deployProxy(
    Vault,
    [TRGY, FTM, mintCap, burnCap, treasury],
    {
      initializer: "vault_init",
    }
  );

  await vault.deployed();

  console.log("TRGY Vault deployed to:", vault.address);

  await setVaultAddress("TRGY", vault.address);
  await setVaultAddressToTreasury(treasury, vault.address)
}

main();
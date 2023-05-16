const { ethers, upgrades } = require("hardhat");

let tokens = {
  TwinERGY: null,
};

async function deployTwinERGY() {
  const TwinERGY = await ethers.getContractFactory("TwinERGY");
  console.log(`deploying TwinERGY token`);

  const TWtoken = await TwinERGY.deploy();

  await TWtoken.deployed();
  
  console.log(`TwinERGY token is deployed at ${TWtoken.address}`);
  tokens.TwinERGY = TWtoken.address;
  return TWtoken.address;
}

async function deployFTMEUROracle() {
  const FTMEUROracle = await ethers.getContractFactory("FTMEUROracle");
  console.log("deploying FTMEUR oracle");

  const ftmEUROracle = await FTMEUROracle.deploy();

  await ftmEUROracle.deployed();

  console.log(`FTMEUROracle is deployed is ${ftmEUROracle.address}`);
  return ftmEUROracle.address;
}

async function setVaultAddress(_name, _vaultAddress) {
  const token = await hre.ethers.getContractAt(`${_name}`, tokens[_name]);

  const txn = await token.addVaultAddress(_vaultAddress);

  console.log(`Set Vault address on ${_name}:`, txn.hash);
}



async function main() {
  const Vault = await ethers.getContractFactory("TwinERGY_Vault");

  const mintCap = 2000;
  const burnCap = 2000;
  const ftm = "0x5dF61835a1FdA0657BCFc386ad3c2053f512Ea91"
  const treasury = "0x5dF61835a1FdA0657BCFc386ad3c2053f512Ea91"

  // deploy tokens and oracle contracts
  const TwinERGY = await deployTwinERGY();

  const FTMEUROracle = await deployFTMEUROracle();

  const vault = await upgrades.deployProxy(
    Vault,
    [TwinERGY, FTMEUROracle, mintCap, burnCap, treasury, ftm],
    {
      initializer: "vault_init",
    }
  );

  await vault.deployed();
  console.log("Twinergy Vault deployed to:", vault.address);

  await setVaultAddress("TwinERGY", vault.address);
}

main();
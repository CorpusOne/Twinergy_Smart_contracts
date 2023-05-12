const { ethers, upgrades } = require("hardhat");

let tokens = {
  TwinERGY: null,
  DER: null,
  KwH: null,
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

async function deployKwH() {
  const KwH = await ethers.getContractFactory("KwH");
  console.log(`deploying KwH token`);

  const kwhToken = await KwH.deploy();

  await kwhToken.deployed();
  
  console.log(`KwH token is deployed at ${kwhToken.address}`);
  tokens.KwH = kwhToken.address;
  return kwhToken.address;
}

async function deployDER() {
  const DER = await ethers.getContractFactory("DER");
  console.log(`deploying DER token`);

  const derToken = await DER.deploy();

  await derToken.deployed();
  
  console.log(`KwH token is deployed at ${derToken.address}`);
  tokens.DER = derToken.address;
  return derToken.address;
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
  const Vault = await ethers.getContractFactory("Vault");

  const mintCap = 2000;
  const burnCap = 2000;
  const ftm = "0x5dF61835a1FdA0657BCFc386ad3c2053f512Ea91"
  const treasury = "0x5dF61835a1FdA0657BCFc386ad3c2053f512Ea91"

  // deploy tokens and oracle contracts
  const TwinERGY = await deployTwinERGY();
  const KwH = await deployKwH();
  const DER = await deployDER();

  const FTMEUROracle = await deployFTMEUROracle();

  const vault = await upgrades.deployProxy(
    Vault,
    [TwinERGY, KwH, DER, FTMEUROracle, mintCap, burnCap, treasury, ftm],
    {
      initializer: "vault_init",
    }
  );

  await vault.deployed();
  console.log("Vault deployed to:", vault.address);

  await setVaultAddress("TwinERGY", vault.address);
  await setVaultAddress("KwH", vault.address);
  await setVaultAddress("DER", vault.address);
}

main();
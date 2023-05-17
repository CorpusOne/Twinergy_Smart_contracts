const { expect } = require("chai");
const { ethers, upgrades } = require("hardhat");

let tokens = {
  TRGY: null,
  FTM: null,
};
const mintCap = 2000;
const burnCap = 2000;
const treasury = "0x9a98a97273282438B8EBf542f7E172D9F7F151B2";
let FTM;
let TRGY;
let FTMEUROracle;
let faucet;

// Deploy TRGY token
async function deployTRGY() {
  const TRGY = await ethers.getContractFactory("TRGY");
  console.log(`deploying TRGY token`);

  const TWtoken = await TRGY.deploy();

  const TRG = await TWtoken.deployed();
  
  console.log(`TRGY token is deployed at ${TRG.address}`);
  tokens.TRGY = TRG.address;
  return TRG;
}

// Deploy Oracle
async function deployFTMEUROracle() {
  const FTMEUROracle = await ethers.getContractFactory("FTMEUROracle");
  console.log("deploying FTMEUR oracle");

  const ftmEUROracle = await FTMEUROracle.deploy();

  await ftmEUROracle.deployed();

  console.log(`FTMEUROracle is deployed is ${ftmEUROracle.address}`);
  return ftmEUROracle.address;
}

// Deploy Test FTM
async function deployFTM() {
  const FTM = await ethers.getContractFactory("FTM");
  console.log(`deploying test FTM token`);

  const _FTM = await FTM.deploy();

  const ftm = await _FTM.deployed();
  
  console.log(`FTM token is deployed at ${ftm.address}`);
  tokens.FTM = ftm.address;
  return ftm;
}

// Deploy Faucet
async function deployFaucet() {
  const Faucet = await ethers.getContractFactory("Faucet");
  console.log(`deploying FTM Faucet`);

  const _Faucet = await Faucet.deploy();

   const faucet = await _Faucet.deployed();
  
  console.log(`Faucet token is deployed at ${faucet.address}`);
  return faucet;
}

// Main deploy function
async function deploy(){
  FTM = await deployFTM()


  // deploy token and oracle contracts
  TRGY = await deployTRGY();
  FTMEUROracle = await deployFTMEUROracle()

  // Deploy Faucet
  faucet = await deployFaucet()
}

describe("Testing TRGY Token, TRGY Vault, Oracle", function () {
  let Vault;
  let _vault;
  let _owner;
  let _tRGY_Bal;

  before(async() => {
      Vault = await ethers.getContractFactory("TRGY_Vault");

      // Run main deployer
      await deploy();

      // Configure faucet
      await faucet.setToken("FTM", FTM.address)

      // send FTM to ethers owner
      const [owner] = await ethers.getSigners();
      _owner = owner;
    
      await faucet.getAsset("FTM", owner.address)
        
      
      const vault = await upgrades.deployProxy(
        Vault,
        [TRGY.address, FTM.address, mintCap, burnCap, treasury, FTMEUROracle],
        {
          initializer: "vault_init",
        }
      );

      
      _vault = await vault.deployed();
      console.log("Trgy Vault deployed to:", _vault.address);

      // Approve vault spending on FTM
      await FTM.approve(_vault.address, ethers.utils.parseEther("100"))

      // configure TRGY with vault
      await TRGY.addVaultAddress(_vault.address);

  })


  it("Should deposit FTM token ", async () => {
      await _vault.mint(10);
      let ftm_totalsupply = await FTM.totalSupply();
      let ftmBalance = await FTM.balanceOf(_owner.address)
      expect(ftm_totalsupply).to.greaterThan(ftmBalance);
  })

  it("Should mint TRGY token", async () => {
    let tRGY_Bal = await TRGY.balanceOf(_owner.address);
    _tRGY_Bal = Number(tRGY_Bal._hex)
    expect(_tRGY_Bal).to.greaterThan(0);
  })

 

  it("Should pause TRGY vault", async () => {
      await _vault.pauseVault()
      let paused = await _vault.paused()
      expect(paused).to.equal(true);
  })

  it("Should not deposit FTM token", async () => {
    try {
      await _vault.mint(10);
    } catch (error) {
      expect(error.message).to.equal("VM Exception while processing transaction: reverted with reason string 'All activities have been haulted'");
    }
   
  })

  it("Should not mint TRGY Token", async () => {
    let tRGY_Bal = await TRGY.balanceOf(_owner.address);
    expect(Number(tRGY_Bal._hex)).to.equal(_tRGY_Bal);
  })

  it("Should unpause vault", async () => {
    await _vault.unPauseVault()
    let paused = await _vault.paused()
    expect(paused).to.equal(false);
})

  it("Should deposit FTM Token", async () => {
    await _vault.mint(10);
    let ftm_totalsupply = await FTM.totalSupply();
    let ftmBalance = await FTM.balanceOf(_owner.address)
    expect(ftm_totalsupply).to.greaterThan(ftmBalance);
  })

  it("Should mint TRGY Token", async () => {
  let tRGY_Bal = await TRGY.balanceOf(_owner.address);
  expect(Number(tRGY_Bal._hex)).to.greaterThan(0);
  })
    
});

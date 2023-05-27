const { expect } = require("chai");
const { ethers, upgrades } = require("hardhat");

let tokens = {
  TRGY: null,
  FFTM: null,
};
const mintCap = 2000;
const burnCap = 2000;
let treasury;
let FFTM;
let TRGY;
let faucet;

// Deploy TRGY token
async function deployTRGY() {
  const TRGY = await ethers.getContractFactory("TRGY");
  console.log(`deploying TRGY token`);

  const TWtoken = await TRGY.deploy();

  const _TRGY = await TWtoken.deployed();
  
  console.log(`TRGY token is deployed at ${_TRGY.address}`);
  tokens.TRGY = _TRGY.address;
  return _TRGY;
}

// Deploy Test FFTM
async function deployFFTM() {
  const FFTM = await ethers.getContractFactory("FFTM");
  console.log(`deploying test FFTM token`);

  const _FFTM = await FFTM.deploy();

  const fftm = await _FFTM.deployed();
  
  console.log(`FTM token is deployed at ${fftm.address}`);
  tokens.FFTM = fftm.address;
  return fftm;
}

// Deploy Faucet
async function deployFaucet() {
  const Faucet = await ethers.getContractFactory("Faucet");
  console.log(`deploying FFTM Faucet`);

  const _Faucet = await Faucet.deploy();

   const faucet = await _Faucet.deployed();
  
  console.log(`Faucet token is deployed at ${faucet.address}`);
  return faucet;
}

// Deploy Treasury
async function deployTreasury() {
  const Treasury = await ethers.getContractFactory("Treasury");
  console.log(`deploying  Treasury`);

  const _Treasury = await upgrades.deployProxy(
    Treasury,
    [FFTM.address],
    {
      initializer: "treasury_init",
    }
  );

   const treasury = await _Treasury.deployed();
  
  console.log(`Treasury token is deployed at ${treasury.address}`);
  return treasury;
}

// Main deploy function
async function deploy(){
  // Deploy FFTM
  FFTM = await deployFFTM()

  // deploy token and oracle contracts
  TRGY = await deployTRGY();

  // Deploy Faucet
  faucet = await deployFaucet()

  // Deploy Treasury
  treasury = await deployTreasury()
 
}

describe("Testing TRGY Token, TRGY Vault and Treasury", function () {
  let Vault;
  let _vault;
  let _owner;
  let _TRGY_Bal;

  before(async() => {
      Vault = await ethers.getContractFactory("TRGY_Vault");

      // Run main deployer
      await deploy();

      // Configure faucet
      await faucet.setToken("FFTM", FFTM.address)

      // send FTM to ethers owner
      const [owner] = await ethers.getSigners();
      _owner = owner;
    
      await faucet.getAsset("FFTM", owner.address)
        
      
      const vault = await upgrades.deployProxy(
        Vault,
        [TRGY.address, FFTM.address, ethers.utils.parseUnits(String(mintCap)), ethers.utils.parseUnits(String(burnCap)), treasury.address],
        {
          initializer: "vault_init",
        }
      );

      
      _vault = await vault.deployed();
      console.log("TRGY Vault deployed at:", _vault.address);

      // Approve vault spending on FFTM
      await FFTM.approve(_vault.address, ethers.utils.parseEther("100"))

      // configuring
      await TRGY.addVaultAddress(_vault.address);
      await treasury.addTRGYVault(_vault.address);
  })


  it("Should deposit FFTM token ", async () => {
      await _vault.mint(ethers.utils.parseUnits(String(10), "ether"),);
      let ftm_totalsupply = await FFTM.totalSupply();
      let ftmBalance = await FFTM.balanceOf(_owner.address)
      expect(ftm_totalsupply).to.greaterThan(ftmBalance);
  })

  it("Should mint TRGY token", async () => {
    let TRGY_Bal = await TRGY.balanceOf(_owner.address);
    _TRGY_Bal = Number(TRGY_Bal._hex)
    expect(_TRGY_Bal).to.greaterThan(0);
  })

  it("Should withdraw FFTM token", async () => {
    await _vault.withdraw(ethers.utils.parseUnits(String(2), "ether"), "FTM")
    let ftmBalance = await FFTM.balanceOf(_owner.address)
    expect(999999992000000000000000001n).to.equal(ftmBalance);
  })

  it("Should pause TRGY vault", async () => {
      await _vault.pauseVault()
      let paused = await _vault.paused()
      expect(paused).to.equal(true);
  })

  it("Should not deposit FTM token", async () => {
    try {
      await _vault.mint(ethers.utils.parseUnits(String(10), "ether"),);
    } catch (error) {
      expect(error.message).to.equal("VM Exception while processing transaction: reverted with reason string 'All activities have been haulted'");
    }
   
  })

  it("Should not mint TRGY Token", async () => {
    let TRGY_Bal = await TRGY.balanceOf(_owner.address);
    expect(Number(TRGY_Bal._hex)).to.equal(_TRGY_Bal);
  })
  it("Should not withdraw FFTM token", async () => {
    try {
      await _vault.withdraw(ethers.utils.parseUnits(String(2), "ether"), "FTM")
    } catch (error) {
      expect(error.message).to.equal("VM Exception while processing transaction: reverted with reason string 'All activities have been haulted'");
    }
  })

  it("Should unpause vault", async () => {
    await _vault.unPauseVault()
    let paused = await _vault.paused()
    expect(paused).to.equal(false);
})

  it("Should deposit FTM Token", async () => {
    await _vault.mint(ethers.utils.parseUnits(String(10), "ether"),);
    let ftm_totalsupply = await FFTM.totalSupply();
    let ftmBalance = await FFTM.balanceOf(_owner.address)
    expect(ftm_totalsupply).to.greaterThan(ftmBalance);
  })

  it("Should mint TRGY Token", async () => {
  let tRGY_Bal = await TRGY.balanceOf(_owner.address);
  expect(Number(tRGY_Bal._hex)).to.greaterThan(0);
  })

  it("Should withdraw FFTM token", async () => {
    await _vault.withdraw(ethers.utils.parseUnits(String(2), "ether"), "FTM")
    let ftmBalance = await FFTM.balanceOf(_owner.address)
    expect(999999984000000000000000001n).to.equal(ftmBalance);
  })
    
});

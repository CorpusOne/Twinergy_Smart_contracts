const { expect } = require("chai");
const { ethers, upgrades } = require("hardhat");


let WATT;
let DRR;
  

// Deploy WATT token
  async function deployWATT() {
    const WATT = await ethers.getContractFactory("WATT");
    console.log(`deploying WATT token`);
  
    const wattToken = await WATT.deploy();
  
    await wattToken.deployed();
    
    console.log(`WATT token is deployed at ${wattToken.address}`);
    return wattToken;
  }
  
// Deploy DRR token
  async function deployDRR() {
      const DRR = await ethers.getContractFactory("DRR");
      console.log(`deploying DRR token`);
    
      const drrToken = await DRR.deploy();
    
      await drrToken.deployed();
      
      console.log(`DRR token is deployed at ${drrToken.address}`);
      return drrToken;
    }

// Main deploy function
async function deploy(){
    // Deploy WATT
    WATT = await deployWATT()
  
    // deploy token and oracle contracts
    DRR = await deployDRR();
  }

  describe("Testing Energy Vault, DRR and WATT tokens", function () {
    let Vault;
    let _vault;
    let _owner;

  
    before(async() => {
        Vault = await ethers.getContractFactory("Energy_Vault");

        // deploy tokens
        await deploy()

        const [owner] = await ethers.getSigners();
        _owner = owner;
      
  
        console.log("deploying Energy Vault");
      
        const vault = await upgrades.deployProxy(
          Vault,
          [WATT.address, DRR.address],
          {
            initializer: "vault_init",
          }
        );
      
        _vault = await vault.deployed();
      
        console.log("Energy Vault deployed to:", _vault.address);

        await WATT.addVaultAddress(_vault.address);
        await DRR.addVaultAddress(_vault.address);
    })
  
  
    it("Should mint WATT token ", async () => {
        await _vault.mintWATT(ethers.utils.parseUnits(String(10), "ether"), _owner.address);
        let watt_totalsupply = await WATT.totalSupply();
        let wattBalance = await WATT.balanceOf(_owner.address)
        expect(watt_totalsupply).to.greaterThan(wattBalance);
    })
  
    it("Should burn WATT token", async () => {
        await _vault.burnWATT(ethers.utils.parseUnits(String(10), "ether"), _owner.address);
        let watt_totalsupply = await WATT.totalSupply();
        expect(watt_totalsupply).to.equal(0);
    })

    it("Should mint DRR token ", async () => {
        await _vault.mintDRR(ethers.utils.parseUnits(String(10), "ether"), _owner.address);
        let drr_totalsupply = await DRR.totalSupply();
        let drrBalance = await DRR.balanceOf(_owner.address)
        expect(drr_totalsupply).to.greaterThan(drrBalance);
    })
  
    it("Should burn DRR token", async () => {
        await _vault.burnDRR(ethers.utils.parseUnits(String(10), "ether"), _owner.address);
        let drr_totalsupply = await DRR.totalSupply();
        expect(drr_totalsupply).to.equal(0);
    })
  
  
  
    it("Should pause Energy vault", async () => {
        await _vault.pauseVault()
        let paused = await _vault.paused()
        expect(paused).to.equal(true);
    })
  
    it("Should not mint WATT token ", async () => {
        try {
            await _vault.mintWATT(ethers.utils.parseUnits(String(10), "ether"), _owner.address);
          } catch (error) {
            expect(error.message).to.equal("VM Exception while processing transaction: reverted with reason string 'All activities have been haulted'");
          }
    })
  
    it("Should not burn WATT token", async () => {
        try {
            await _vault.burnWATT(ethers.utils.parseUnits(String(10), "ether"), _owner.address);
          } catch (error) {
            expect(error.message).to.equal("VM Exception while processing transaction: reverted with reason string 'All activities have been haulted'");
          }
    })

    it("Should not mint DRR token ", async () => {
        try {
            await _vault.mintDRR(ethers.utils.parseUnits(String(10), "ether"), _owner.address);
          } catch (error) {
            expect(error.message).to.equal("VM Exception while processing transaction: reverted with reason string 'All activities have been haulted'");
          }
    })
  
    it("Should not burn DRR token", async () => {
        try {
            await _vault.burnDRR(ethers.utils.parseUnits(String(10), "ether"), _owner.address);
          } catch (error) {
            expect(error.message).to.equal("VM Exception while processing transaction: reverted with reason string 'All activities have been haulted'");
          }
    })
  
    it("Should unpause vault", async () => {
      await _vault.unPauseVault()
      let paused = await _vault.paused()
      expect(paused).to.equal(false);
  })
  
  it("Should mint WATT token ", async () => {
    await _vault.mintWATT(ethers.utils.parseUnits(String(10), "ether"), _owner.address);
    let watt_totalsupply = await WATT.totalSupply();
    let wattBalance = await WATT.balanceOf(_owner.address)
    expect(watt_totalsupply).to.greaterThan(wattBalance);
})

it("Should burn WATT token", async () => {
    await _vault.burnWATT(ethers.utils.parseUnits(String(10), "ether"), _owner.address);
    let watt_totalsupply = await WATT.totalSupply();
    expect(watt_totalsupply).to.equal(0);
})

it("Should mint DRR token ", async () => {
    await _vault.mintDRR(ethers.utils.parseUnits(String(10), "ether"), _owner.address);
    let drr_totalsupply = await DRR.totalSupply();
    let drrBalance = await DRR.balanceOf(_owner.address)
    expect(drr_totalsupply).to.greaterThan(drrBalance);
})

it("Should burn DRR token", async () => {
    await _vault.burnDRR(ethers.utils.parseUnits(String(10), "ether"), _owner.address);
    let drr_totalsupply = await DRR.totalSupply();
    expect(drr_totalsupply).to.equal(0);
})

      
  });
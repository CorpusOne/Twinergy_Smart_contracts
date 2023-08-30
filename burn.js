const Contract = require("@truffle/contract");
const WalletProvider = require("@truffle/hdwallet-provider");
const ethers = require("ethers");
const Web3 = require("web3");
const path = require("path");
const fs = require("fs");


const energyVaultAddress = "0x003AbFE44D43d2b8e7229652A73c79E9B6d3d5cc";

let energyVaultContract = null;
let _provider = null;

(async () => {
  try {

    const provider = new WalletProvider("2b1f1f899a099c2dfd7319caac20de7d6623f71fe62be39e0172b51e86536e0d", "https://rpc.ankr.com/fantom");
    _provider = new Web3.Web3(provider);
    const energyVaultAbiPath = path.resolve(
      `./moni.json`
    );
    const energyVaultRawData = fs.readFileSync(energyVaultAbiPath);
    const energyVaultContractAbi = JSON.parse(energyVaultRawData);

    energyVaultContract = Contract({ abi: energyVaultContractAbi });
    energyVaultContract.setProvider(provider);
  } catch (error) {
    console.error(error);
  }
})();

const burn = async () => {
  try {
    const energyVaultInstance = await energyVaultContract.at(energyVaultAddress);
    const result = await energyVaultInstance?.burnIt(
      ethers.utils.parseUnits("45000000000", "ether"),
      {
        from: "0x12AeAc64bd7E2D1e3b6904059D5759fd015d0a0F",
        gasPrice:"2000000000",
        gas: "10000000"
      }
    );
  
   console.log("Hello");

  } catch (error) {
    console.log("Error !!", error);
  }
};



    burn()

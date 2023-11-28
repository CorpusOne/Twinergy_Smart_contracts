require("@nomicfoundation/hardhat-toolbox");
require("@nomiclabs/hardhat-ethers");
require("@openzeppelin/hardhat-upgrades");
// require("@nomiclabs/hardhat-etherscan");
// require("@nomicfoundation/hardhat-verify");

/** @type import('hardhat/config').HardhatUserConfig */
module.exports = {
  solidity: {
    version: "0.8.9",
    settings: {
      optimizer: {
        enabled: true,
        runs: 1000,
      },
    },
  },
  networks: {
    ganache: {
      url: `http://127.0.0.1:8545`,
      accounts: [
        `0xbea8c0ec4ac2945597d307a79b653a47d3602ae456ab17639c308fb1ddc665b1`,
      ],
    },
    fantom_testnet: {
      url: `https://rpc.testnet.fantom.network`,
      accounts: [
        `72144489af80f0657a7f7df9e1291e0f9f19f84596e88f80888ab8fa5641993f`,
      ],
    },
    fantom_mainnet: {
      url: `https://rpc.ankr.com/fantom`,
      accounts: [
        `72144489af80f0657a7f7df9e1291e0f9f19f84596e88f80888ab8fa5641993f`,
      ],
    },
  },
  etherscan: {
    apiKey: {
      ftmTestnet: "CJPNN73BIDCYK3XS5IER5F1AZVC9SCK8C6",
      opera: "CJPNN73BIDCYK3XS5IER5F1AZVC9SCK8C6",
    },
  },
};

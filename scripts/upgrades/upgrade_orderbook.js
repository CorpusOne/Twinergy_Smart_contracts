const { ethers, upgrades } = require("hardhat");

// Current Address of the OrderBook
const currentOrderBookAddress = "0x8e9b8426dC00d0A94149d7Bc938CF6c4cDcd8834";

async function main() {
  const upgradedOrderBook = await ethers.getContractFactory("OrderBook");

  const oderBook = await upgrades.upgradeProxy(currentOrderBookAddress, upgradedOrderBook);

  console.log("OderBook upgraded", oderBook.address);
}

main();

const { ethers, upgrades } = require("hardhat");

// Current Address of the OrderBook
const currentOrderBookAddress = "0x12c7BEF2b119a576f04B9332aFD91Ad9cE5e3f67";

async function main() {
  const upgradedOrderBook = await ethers.getContractFactory("OrderBook");

  const oderBook = await upgrades.upgradeProxy(currentOrderBookAddress, upgradedOrderBook);

  console.log("OderBook upgraded", oderBook.address);
}

main();

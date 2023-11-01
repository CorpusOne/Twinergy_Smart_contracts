const { ethers, upgrades } = require("hardhat");

// Current Address of the OrderBook
const currentOrderBookAddress = "0x1204a7149814f7DF24d09195174407fd7400bC8a";

async function main() {
  const upgradedOrderBook = await ethers.getContractFactory("OrderBook");

  const oderBook = await upgrades.upgradeProxy(currentOrderBookAddress, upgradedOrderBook);

  console.log("OderBook upgraded", oderBook.address);
}

main();

const { ethers, upgrades } = require("hardhat");

// Current Address of the OrderBook
const currentOrderBookAddress = "0x6777fA0596923A751D86d87CD46cA8EE4e364049";

async function main() {
  const upgradedOrderBook = await ethers.getContractFactory("OrderBook");

  const oderBook = await upgrades.upgradeProxy(currentOrderBookAddress, upgradedOrderBook);

  console.log("OderBook upgraded", oderBook.address);
}

main();

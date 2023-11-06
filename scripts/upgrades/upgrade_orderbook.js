const { ethers, upgrades } = require("hardhat");

// Current Address of the OrderBook
const currentOrderBookAddress = "0xC52e88650A9E07b63daA6769DEa497354a53D5e1";

async function main() {
  const upgradedOrderBook = await ethers.getContractFactory("OrderBook");

  const oderBook = await upgrades.upgradeProxy(currentOrderBookAddress, upgradedOrderBook);

  console.log("OderBook upgraded", oderBook.address);
}

main();

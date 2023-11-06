const { ethers, upgrades } = require("hardhat");


async function main() {
  const OrderBook = await ethers.getContractFactory("OrderBook");

  const orderBook = await upgrades.deployProxy(
    OrderBook,
    ["0x4c37E37606E86c2AFcC864B104cB623f4a747912", "0x1255b5f197b574Ba9783A08C4c0360DDC9bA4d0C"],
    {
      initializer: "init",
    }
  );

  await orderBook.deployed();

  console.log("Order book deployed to:", orderBook.address);

  // Set price Oracle
  await orderBook.addPriceOracle("0xfE16f3b2eDEDc90809c03969E912687dB3681F03")


}

main();
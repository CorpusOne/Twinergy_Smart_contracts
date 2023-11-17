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
  // Set treasury
  await orderBook.setTreasury("0x672432e4E2Fc668721CE1fDFA2245fD235724977");
  // Set spread
  await orderBook.setSpread(ethers.utils.parseUnits(String(0.1), 18));
  // Set spread
  await orderBook.setFee(ethers.utils.parseUnits(String(0.3), 18));
}

main();
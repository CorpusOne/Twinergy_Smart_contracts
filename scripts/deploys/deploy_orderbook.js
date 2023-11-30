const { ethers, upgrades } = require("hardhat");


async function main() {
  const OrderBook = await ethers.getContractFactory("OrderBook");

  const orderBook = await upgrades.deployProxy(
    OrderBook,
    ["0x5c6350B7857B4a60Bd0B7ADB04c2d2Cb808EaA09", "0x4df7Dc34b4aF0CD7D04D25a5f0C8ea4cb6B31816"],
    {
      initializer: "init",
    }
  );

  await orderBook.deployed();

  console.log("Order book deployed to:", orderBook.address);
  // Set treasury
  await orderBook.setTreasury("0x672432e4E2Fc668721CE1fDFA2245fD235724977");
  // Set TRGVault
  await orderBook.setTRGVault("0x5097221069c453B84ba83E11Df99e9d0Bf315016");
  // Set spread
  await orderBook.setSpread(ethers.utils.parseUnits(String(0.01), 18));
  // Set spread
  await orderBook.setFee(ethers.utils.parseUnits(String(0.3), 18));
  console.log("completed");
}

main();


// 0x1a196570B2567e1A7d7adE9C34EB4607cEef7FfD
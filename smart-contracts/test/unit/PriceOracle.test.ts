import { expect } from "chai";
import { ethers } from "hardhat";
import { time } from "@nomicfoundation/hardhat-network-helpers";

describe("PriceOracle", function () {
  async function deployPriceOracle() {
    const PriceOracleFactory = await ethers.getContractFactory("PriceOracle");
    const priceOracle = await PriceOracleFactory.deploy();
    await priceOracle.waitForDeployment();
    return priceOracle;
  }

  it("returns metadata for unknown symbol and marks it stale", async function () {
    const priceOracle = await deployPriceOracle();

    const [price, timestamp, isStale] = await priceOracle.getPriceMetadata("AAPL");

    expect(price).to.equal(0n);
    expect(timestamp).to.equal(0n);
    expect(isStale).to.equal(true);

    await expect(priceOracle.getPrice("AAPL")).to.be.revertedWith("PriceOracle: Price not set");
  });

  it("returns fresh metadata right after updatePrice", async function () {
    const priceOracle = await deployPriceOracle();
    const price = 19525n;

    await priceOracle.updatePrice("AAPL", price);

    const [storedPrice, timestamp, isStale] = await priceOracle.getPriceMetadata("AAPL");
    const latestBlock = await ethers.provider.getBlock("latest");

    expect(storedPrice).to.equal(price);
    expect(timestamp).to.equal(BigInt(latestBlock!.timestamp));
    expect(isStale).to.equal(false);
    expect(await priceOracle.getPrice("AAPL")).to.equal(price);
  });

  it("marks price as stale and getPrice reverts when data is older than staleness window", async function () {
    const priceOracle = await deployPriceOracle();

    await priceOracle.updatePrice("AAPL", 21000);
    await time.increase(3601);

    const [price, timestamp, isStale] = await priceOracle.getPriceMetadata("AAPL");

    expect(price).to.equal(21000n);
    expect(timestamp).to.be.gt(0n);
    expect(isStale).to.equal(true);

    await expect(priceOracle.getPrice("AAPL")).to.be.revertedWith("PriceOracle: Price too old");
  });
});

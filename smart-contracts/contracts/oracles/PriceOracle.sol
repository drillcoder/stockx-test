// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/access/AccessControl.sol";

/**
 * @title PriceOracle
 * @dev Oracle for fetching stock prices (simplified - in production would use Chainlink)
 */
contract PriceOracle is AccessControl {
    bytes32 public constant ORACLE_ROLE = keccak256("ORACLE_ROLE");
    uint256 public constant STALENESS_WINDOW = 3600;

    mapping(string => uint256) public prices;
    mapping(string => uint256) public priceTimestamps;

    event PriceUpdated(string indexed symbol, uint256 price, uint256 timestamp);

    constructor() {
        _grantRole(DEFAULT_ADMIN_ROLE, msg.sender);
        _grantRole(ORACLE_ROLE, msg.sender);
    }

    function updatePrice(string memory symbol, uint256 price) external onlyRole(ORACLE_ROLE) {
        prices[symbol] = price;
        priceTimestamps[symbol] = block.timestamp;
        emit PriceUpdated(symbol, price, block.timestamp);
    }

    function getPrice(string memory symbol) external view returns (uint256) {
        require(prices[symbol] > 0, "PriceOracle: Price not set");
        require(block.timestamp - priceTimestamps[symbol] < STALENESS_WINDOW, "PriceOracle: Price too old");
        return prices[symbol];
    }

    /**
     * @notice Returns current price metadata for a symbol in a single call.
     * @param symbol Ticker symbol used as the price feed key.
     * @return currentPrice Current stored price value for the symbol.
     * @return lastUpdateTimestamp Timestamp of the last successful price update.
     * @return isStale True when getPrice(symbol) would revert at current block timestamp.
     */
    function getPriceMetadata(string memory symbol)
        external
        view
        returns (uint256 currentPrice, uint256 lastUpdateTimestamp, bool isStale)
    {
        currentPrice = prices[symbol];
        lastUpdateTimestamp = priceTimestamps[symbol];

        if (currentPrice == 0) {
            isStale = true;
        } else {
            isStale = block.timestamp - lastUpdateTimestamp >= STALENESS_WINDOW;
        }
    }

    function isValidPrice(string memory symbol, uint256 price, uint256 maxDeviation) external view returns (bool) {
        uint256 currentPrice = prices[symbol];
        if (currentPrice == 0) return false;

        uint256 deviation = price > currentPrice 
            ? ((price - currentPrice) * 100) / currentPrice
            : ((currentPrice - price) * 100) / currentPrice;

        return deviation <= maxDeviation;
    }
}

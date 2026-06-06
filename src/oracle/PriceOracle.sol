// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Ownable} from "@openzeppelin/contracts/access/Ownable.sol";
import {IAggregatorV3Interface} from "../interfaces/IAggregatorV3Interface.sol";
import {IPriceOracle} from "../interfaces/IPriceOracle.sol";

contract PriceOracle is Ownable, IPriceOracle {
    uint256 public constant STALENESS_PERIOD = 1 days;

    mapping(address asset => IAggregatorV3Interface feed) public feeds;

    constructor(address initialOwner) Ownable(initialOwner) {}

    function setFeed(address asset, IAggregatorV3Interface feed) external onlyOwner {
        if (asset == address(0) || address(feed) == address(0)) revert ZeroAddress();
        feeds[asset] = feed;
    }

    function getAssetPrice(address asset) external view returns (uint256 price) {
        IAggregatorV3Interface feed = feeds[asset];
        if (address(feed) == address(0)) revert FeedNotSet(asset);

        (uint80 roundId, int256 answer,, uint256 updatedAt, uint80 answeredInRound) =
            feed.latestRoundData();
        if (answer <= 0) revert InvalidPrice();
        if (answeredInRound < roundId) revert StalePrice();
        if (updatedAt + STALENESS_PERIOD <= block.timestamp) revert StalePrice();

        uint8 feedDecimals = feed.decimals();
        // answer is safe to cast after the positive-price check above.
        // forge-lint: disable-next-line(unsafe-typecast)
        uint256 unsignedAnswer = uint256(answer);
        if (feedDecimals == 18) return unsignedAnswer;
        if (feedDecimals < 18) return unsignedAnswer * 10 ** (18 - feedDecimals);
        return unsignedAnswer / 10 ** (feedDecimals - 18);
    }

    error ZeroAddress();
    error FeedNotSet(address asset);
    error InvalidPrice();
    error StalePrice();
}

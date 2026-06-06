// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {IAggregatorV3Interface} from "../../src/interfaces/IAggregatorV3Interface.sol";

contract MockChainlinkOracle is IAggregatorV3Interface {
    uint8 private immutable DECIMALS;
    uint80 public roundId = 1;
    int256 public answer;
    uint256 public startedAt;
    uint256 public updatedAt;
    uint80 public answeredInRound = 1;

    constructor(uint8 decimals_, int256 initialAnswer) {
        DECIMALS = decimals_;
        setAnswer(initialAnswer);
    }

    function decimals() external view returns (uint8) {
        return DECIMALS;
    }

    function setAnswer(int256 newAnswer) public {
        answer = newAnswer;
        startedAt = block.timestamp;
        updatedAt = block.timestamp;
        answeredInRound = roundId;
    }

    function latestRoundData() external view returns (uint80, int256, uint256, uint256, uint80) {
        return (roundId, answer, startedAt, updatedAt, answeredInRound);
    }
}

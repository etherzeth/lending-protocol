// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

library PercentageMath {
    uint256 public constant BPS = 10_000;

    function percentMul(uint256 value, uint256 bps) internal pure returns (uint256) {
        return (value * bps + BPS / 2) / BPS;
    }
}

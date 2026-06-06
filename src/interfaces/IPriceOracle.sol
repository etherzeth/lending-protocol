// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

interface IPriceOracle {
    function getAssetPrice(address asset) external view returns (uint256 price);
}

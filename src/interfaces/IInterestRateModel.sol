// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

interface IInterestRateModel {
    function calculateBorrowRate(uint256 totalDebt, uint256 availableLiquidity)
        external
        pure
        returns (uint256);

    function calculateSupplyRate(uint256 totalDebt, uint256 availableLiquidity)
        external
        pure
        returns (uint256);
}

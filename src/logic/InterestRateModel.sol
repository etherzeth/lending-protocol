// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {IInterestRateModel} from "../interfaces/IInterestRateModel.sol";
import {WadRayMath} from "../libraries/WadRayMath.sol";

contract InterestRateModel is IInterestRateModel {
    using WadRayMath for uint256;

    uint256 public constant OPTIMAL_UTILIZATION = 0.8e27;
    uint256 public constant BASE_RATE = 0;
    uint256 public constant SLOPE_1 = 0.04e27;
    uint256 public constant SLOPE_2 = 0.75e27;
    uint256 public constant RESERVE_FACTOR = 0.1e27;

    function calculateBorrowRate(uint256 totalDebt, uint256 availableLiquidity)
        external
        pure
        returns (uint256)
    {
        return _calculateBorrowRate(totalDebt, availableLiquidity);
    }

    function calculateSupplyRate(uint256 totalDebt, uint256 availableLiquidity)
        external
        pure
        returns (uint256)
    {
        if (totalDebt == 0) return 0;

        uint256 borrowRate = _calculateBorrowRate(totalDebt, availableLiquidity);
        uint256 utilization = totalDebt.rayDiv(totalDebt + availableLiquidity);
        return borrowRate.rayMul(utilization).rayMul(WadRayMath.RAY - RESERVE_FACTOR);
    }

    function _calculateBorrowRate(uint256 totalDebt, uint256 availableLiquidity)
        internal
        pure
        returns (uint256)
    {
        if (totalDebt == 0) return BASE_RATE;

        uint256 utilization = totalDebt.rayDiv(totalDebt + availableLiquidity);
        if (utilization <= OPTIMAL_UTILIZATION) {
            return BASE_RATE + utilization.rayDiv(OPTIMAL_UTILIZATION).rayMul(SLOPE_1);
        }

        uint256 excess = utilization - OPTIMAL_UTILIZATION;
        uint256 excessRatio = excess.rayDiv(WadRayMath.RAY - OPTIMAL_UTILIZATION);
        return BASE_RATE + SLOPE_1 + excessRatio.rayMul(SLOPE_2);
    }
}

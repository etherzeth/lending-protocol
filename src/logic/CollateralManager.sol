// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {PercentageMath} from "../libraries/PercentageMath.sol";
import {WadRayMath} from "../libraries/WadRayMath.sol";

library CollateralManager {
    using PercentageMath for uint256;

    uint256 public constant MINIMUM_HEALTH_FACTOR = 1e18;

    struct AssetConfig {
        uint256 ltv;
        uint256 liquidationThreshold;
        uint256 liquidationBonus;
        bool enabled;
    }

    function validateConfig(AssetConfig memory config) internal pure {
        if (!config.enabled) revert AssetDisabled();
        if (config.ltv > config.liquidationThreshold) revert InvalidRiskConfig();
        if (config.liquidationThreshold > PercentageMath.BPS) revert InvalidRiskConfig();
    }

    function assetValue(uint256 amount, uint256 price) internal pure returns (uint256) {
        return WadRayMath.wadMul(amount, price);
    }

    function availableBorrow(uint256 collateralValue, uint256 debtValue, uint256 ltv)
        internal
        pure
        returns (uint256)
    {
        uint256 borrowLimit = collateralValue.percentMul(ltv);
        if (borrowLimit <= debtValue) return 0;
        return borrowLimit - debtValue;
    }

    function healthFactor(uint256 collateralValue, uint256 debtValue, uint256 liquidationThreshold)
        internal
        pure
        returns (uint256)
    {
        if (debtValue == 0) return type(uint256).max;
        return WadRayMath.wadDiv(collateralValue.percentMul(liquidationThreshold), debtValue);
    }

    error AssetDisabled();
    error InvalidRiskConfig();
}

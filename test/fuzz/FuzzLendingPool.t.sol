// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Test} from "forge-std/Test.sol";
import {CollateralManager} from "../../src/logic/CollateralManager.sol";

contract FuzzLendingPoolTest is Test {
    function testFuzz_healthFactor_neverOverflows(
        uint256 collateralValue,
        uint256 debtValue,
        uint256 threshold
    ) public pure {
        collateralValue = (collateralValue % 1e30) + 1 ether;
        debtValue = (debtValue % collateralValue) + 1;
        threshold = (threshold % 10_000) + 1;

        uint256 healthFactor = CollateralManager.healthFactor(collateralValue, debtValue, threshold);
        assertGt(healthFactor, 0);
    }
}

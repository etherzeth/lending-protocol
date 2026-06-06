// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Test} from "forge-std/Test.sol";
import {CollateralManager} from "../../src/logic/CollateralManager.sol";

contract CollateralManagerHarness {
    function healthFactor(uint256 collateralValue, uint256 debtValue, uint256 threshold)
        external
        pure
        returns (uint256)
    {
        return CollateralManager.healthFactor(collateralValue, debtValue, threshold);
    }

    function availableBorrow(uint256 collateralValue, uint256 debtValue, uint256 ltv)
        external
        pure
        returns (uint256)
    {
        return CollateralManager.availableBorrow(collateralValue, debtValue, ltv);
    }
}

contract CollateralManagerTest is Test {
    CollateralManagerHarness internal manager;

    function setUp() public {
        manager = new CollateralManagerHarness();
    }

    function test_healthFactor_debtZero_returnsMax() public view {
        assertEq(manager.healthFactor(100 ether, 0, 8000), type(uint256).max);
    }

    function test_availableBorrow_respectsLtv() public view {
        assertEq(manager.availableBorrow(2000 ether, 500 ether, 7500), 1000 ether);
    }
}

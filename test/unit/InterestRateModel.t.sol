// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Test} from "forge-std/Test.sol";
import {InterestRateModel} from "../../src/logic/InterestRateModel.sol";

contract InterestRateModelTest is Test {
    InterestRateModel internal model;

    function setUp() public {
        model = new InterestRateModel();
    }

    function test_calculateBorrowRate_zeroDebt_returnsBaseRate() public view {
        assertEq(model.calculateBorrowRate(0, 100 ether), 0);
    }

    function test_calculateBorrowRate_optimalUtilization_returnsSlopeOne() public view {
        uint256 rate = model.calculateBorrowRate(80 ether, 20 ether);
        assertApproxEqAbs(rate, 0.04e27, 1);
    }

    function test_calculateBorrowRate_aboveOptimal_usesJumpSlope() public view {
        uint256 rate = model.calculateBorrowRate(90 ether, 10 ether);
        assertGt(rate, 0.04e27);
    }
}

// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {LendingPoolTest} from "../unit/LendingPool.t.sol";

contract FullFlowTest is LendingPoolTest {
    function test_fullFlow_depositBorrowRepayWithdraw() public {
        _depositWethCollateral(1 ether);

        vm.prank(borrower);
        pool.borrow(address(usdc), 1000 ether, 0, borrower);

        vm.warp(block.timestamp + 12 hours);

        vm.startPrank(borrower);
        usdc.approve(address(pool), 1000 ether);
        pool.repay(address(usdc), 1000 ether, 0, borrower);
        pool.withdraw(address(weth), 1 ether, borrower);
        vm.stopPrank();

        assertEq(pool.debtBalances(borrower, address(usdc)), 0);
        assertEq(pool.collateralBalances(borrower, address(weth)), 0);
    }
}

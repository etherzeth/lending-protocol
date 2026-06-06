// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Test} from "forge-std/Test.sol";
import {LendingPool} from "../../src/core/LendingPool.sol";
import {InterestRateModel} from "../../src/logic/InterestRateModel.sol";
import {PriceOracle} from "../../src/oracle/PriceOracle.sol";
import {AToken} from "../../src/tokens/AToken.sol";
import {DebtToken} from "../../src/tokens/DebtToken.sol";
import {MockERC20} from "../mocks/MockERC20.sol";
import {MockChainlinkOracle} from "../mocks/MockChainlinkOracle.sol";

contract LendingPoolTest is Test {
    address internal owner = address(0xA11CE);
    address internal lender = address(0xB0B);
    address internal borrower = address(0xCAFE);
    address internal liquidator = address(0xD00D);

    LendingPool internal pool;
    PriceOracle internal oracle;
    InterestRateModel internal rateModel;
    MockERC20 internal weth;
    MockERC20 internal usdc;
    MockChainlinkOracle internal wethFeed;
    MockChainlinkOracle internal usdcFeed;

    function setUp() public {
        vm.warp(100 days);
        vm.startPrank(owner);
        oracle = new PriceOracle(owner);
        rateModel = new InterestRateModel();
        pool = new LendingPool(oracle, rateModel, owner);

        weth = new MockERC20("Wrapped Ether", "WETH", 18);
        usdc = new MockERC20("USD Coin", "USDC", 18);
        wethFeed = new MockChainlinkOracle(8, 2000e8);
        usdcFeed = new MockChainlinkOracle(8, 1e8);

        oracle.setFeed(address(weth), wethFeed);
        oracle.setFeed(address(usdc), usdcFeed);
        pool.addReserve(address(weth), "Lending WETH", "aWETH", 7500, 8000, 500);
        pool.addReserve(address(usdc), "Lending USDC", "aUSDC", 8000, 8500, 500);
        vm.stopPrank();

        weth.mint(borrower, 2 ether);
        usdc.mint(lender, 5000 ether);
        usdc.mint(liquidator, 5000 ether);

        vm.startPrank(lender);
        usdc.approve(address(pool), type(uint256).max);
        pool.deposit(address(usdc), 5000 ether, lender);
        vm.stopPrank();
    }

    function test_deposit_validAmount_mintsAToken() public {
        vm.startPrank(borrower);
        weth.approve(address(pool), 1 ether);
        pool.deposit(address(weth), 1 ether, borrower);
        vm.stopPrank();

        (address aToken,) = pool.getReserveTokens(address(weth));
        assertEq(AToken(aToken).balanceOf(borrower), 1 ether);
        assertEq(pool.collateralBalances(borrower, address(weth)), 1 ether);
    }

    function test_borrow_withinLtv_mintsDebtAndTransfersAsset() public {
        _depositWethCollateral(1 ether);

        vm.prank(borrower);
        pool.borrow(address(usdc), 1000 ether, 0, borrower);

        (, address debtToken) = pool.getReserveTokens(address(usdc));
        assertEq(DebtToken(debtToken).balanceOf(borrower), 1000 ether);
        assertEq(usdc.balanceOf(borrower), 1000 ether);
    }

    function test_borrow_exceedLtv_reverts() public {
        _depositWethCollateral(1 ether);

        vm.prank(borrower);
        vm.expectRevert();
        pool.borrow(address(usdc), 1501 ether, 0, borrower);
    }

    function test_repay_existingDebt_burnsDebt() public {
        _depositWethCollateral(1 ether);
        vm.prank(borrower);
        pool.borrow(address(usdc), 1000 ether, 0, borrower);

        vm.startPrank(borrower);
        usdc.approve(address(pool), 1000 ether);
        uint256 repaid = pool.repay(address(usdc), 1000 ether, 0, borrower);
        vm.stopPrank();

        assertEq(repaid, 1000 ether);
        assertEq(pool.debtBalances(borrower, address(usdc)), 0);
    }

    function test_withdraw_afterRepay_succeeds() public {
        _depositWethCollateral(1 ether);
        vm.prank(borrower);
        pool.borrow(address(usdc), 1000 ether, 0, borrower);
        vm.startPrank(borrower);
        usdc.approve(address(pool), 1000 ether);
        pool.repay(address(usdc), 1000 ether, 0, borrower);
        pool.withdraw(address(weth), 1 ether, borrower);
        vm.stopPrank();

        assertEq(weth.balanceOf(borrower), 2 ether);
    }

    function test_liquidationCall_belowHealthFactor_seizesCollateral() public {
        _depositWethCollateral(1 ether);
        vm.prank(borrower);
        pool.borrow(address(usdc), 1400 ether, 0, borrower);
        wethFeed.setAnswer(1000e8);

        vm.startPrank(liquidator);
        usdc.approve(address(pool), 500 ether);
        pool.liquidationCall(address(weth), address(usdc), borrower, 500 ether, false);
        vm.stopPrank();

        assertLt(pool.collateralBalances(borrower, address(weth)), 1 ether);
        assertGt(weth.balanceOf(liquidator), 0);
    }

    function _depositWethCollateral(uint256 amount) internal {
        vm.startPrank(borrower);
        weth.approve(address(pool), amount);
        pool.deposit(address(weth), amount, borrower);
        vm.stopPrank();
    }
}

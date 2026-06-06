// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

abstract contract LendingPoolEvents {
    event ReserveAdded(
        address indexed asset,
        address indexed aToken,
        address indexed debtToken,
        uint256 ltv,
        uint256 liquidationThreshold,
        uint256 liquidationBonus
    );
    event Deposit(
        address indexed asset, address indexed user, address indexed onBehalfOf, uint256 amount
    );
    event Withdraw(address indexed asset, address indexed user, address indexed to, uint256 amount);
    event Borrow(address indexed asset, address indexed user, uint256 amount, uint256 borrowRate);
    event Repay(
        address indexed asset, address indexed user, address indexed repayer, uint256 amount
    );
    event LiquidationCall(
        address indexed collateral,
        address indexed debt,
        address indexed user,
        uint256 debtToCover,
        uint256 liquidatedCollateralAmount,
        address liquidator
    );
}

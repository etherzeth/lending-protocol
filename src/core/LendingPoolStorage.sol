// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {AToken} from "../tokens/AToken.sol";
import {DebtToken} from "../tokens/DebtToken.sol";
import {IInterestRateModel} from "../interfaces/IInterestRateModel.sol";
import {IPriceOracle} from "../interfaces/IPriceOracle.sol";

abstract contract LendingPoolStorage {
    struct ReserveData {
        bool active;
        AToken aToken;
        DebtToken debtToken;
        uint256 totalDeposits;
        uint256 totalDebt;
        uint256 ltv;
        uint256 liquidationThreshold;
        uint256 liquidationBonus;
    }

    mapping(address asset => ReserveData reserve) public reserves;
    address[] public reserveList;

    mapping(address user => mapping(address asset => uint256 amount)) public collateralBalances;
    mapping(address user => mapping(address asset => uint256 amount)) public debtBalances;

    IPriceOracle public priceOracle;
    IInterestRateModel public interestRateModel;
}

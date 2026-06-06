// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {SafeERC20} from "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import {Ownable} from "@openzeppelin/contracts/access/Ownable.sol";
import {ReentrancyGuard} from "@openzeppelin/contracts/utils/ReentrancyGuard.sol";
import {LendingPoolEvents} from "./LendingPoolEvents.sol";
import {LendingPoolStorage} from "./LendingPoolStorage.sol";
import {AToken} from "../tokens/AToken.sol";
import {DebtToken} from "../tokens/DebtToken.sol";
import {CollateralManager} from "../logic/CollateralManager.sol";
import {IInterestRateModel} from "../interfaces/IInterestRateModel.sol";
import {IPriceOracle} from "../interfaces/IPriceOracle.sol";
import {ILendingPool} from "../interfaces/ILendingPool.sol";

contract LendingPool is
    ILendingPool,
    Ownable,
    ReentrancyGuard,
    LendingPoolStorage,
    LendingPoolEvents
{
    using SafeERC20 for IERC20;

    uint256 public constant WAD = 1e18;
    uint256 public constant BPS = 10_000;

    constructor(IPriceOracle oracle, IInterestRateModel rateModel, address initialOwner)
        Ownable(initialOwner)
    {
        if (address(oracle) == address(0) || address(rateModel) == address(0)) {
            revert ZeroAddress();
        }
        priceOracle = oracle;
        interestRateModel = rateModel;
    }

    function addReserve(
        address asset,
        string memory tokenName,
        string memory tokenSymbol,
        uint256 ltv,
        uint256 liquidationThreshold,
        uint256 liquidationBonus
    ) external onlyOwner {
        if (asset == address(0)) revert ZeroAddress();
        if (reserves[asset].active) revert ReserveAlreadyExists(asset);

        CollateralManager.validateConfig(
            CollateralManager.AssetConfig({
                ltv: ltv,
                liquidationThreshold: liquidationThreshold,
                liquidationBonus: liquidationBonus,
                enabled: true
            })
        );

        AToken aToken = new AToken(asset, address(this), tokenName, tokenSymbol);
        DebtToken debtToken = new DebtToken(
            asset, address(this), string.concat("Debt ", tokenName), string.concat("d", tokenSymbol)
        );

        reserves[asset] = ReserveData({
            active: true,
            aToken: aToken,
            debtToken: debtToken,
            totalDeposits: 0,
            totalDebt: 0,
            ltv: ltv,
            liquidationThreshold: liquidationThreshold,
            liquidationBonus: liquidationBonus
        });
        reserveList.push(asset);

        emit ReserveAdded(
            asset, address(aToken), address(debtToken), ltv, liquidationThreshold, liquidationBonus
        );
    }

    function deposit(address asset, uint256 amount, address onBehalfOf) external nonReentrant {
        ReserveData storage reserve = _activeReserve(asset);
        if (amount == 0) revert ZeroAmount();
        if (onBehalfOf == address(0)) revert ZeroAddress();

        reserve.totalDeposits += amount;
        collateralBalances[onBehalfOf][asset] += amount;
        reserve.aToken.mint(onBehalfOf, amount);

        IERC20(asset).safeTransferFrom(msg.sender, address(this), amount);
        emit Deposit(asset, msg.sender, onBehalfOf, amount);
    }

    function withdraw(address asset, uint256 amount, address to)
        external
        nonReentrant
        returns (uint256)
    {
        ReserveData storage reserve = _activeReserve(asset);
        if (amount == 0) revert ZeroAmount();
        if (to == address(0)) revert ZeroAddress();
        if (collateralBalances[msg.sender][asset] < amount) revert InsufficientBalance();

        collateralBalances[msg.sender][asset] -= amount;
        reserve.totalDeposits -= amount;
        reserve.aToken.burn(msg.sender, amount);

        (,, uint256 availableBorrow, uint256 healthFactor) = getUserAccountData(msg.sender);
        if (availableBorrow == 0 && healthFactor < WAD) revert HealthFactorTooLow(healthFactor);

        IERC20(asset).safeTransfer(to, amount);
        emit Withdraw(asset, msg.sender, to, amount);
        return amount;
    }

    function borrow(address asset, uint256 amount, uint256, address onBehalfOf)
        external
        nonReentrant
    {
        ReserveData storage reserve = _activeReserve(asset);
        if (amount == 0) revert ZeroAmount();
        if (onBehalfOf == address(0)) revert ZeroAddress();

        uint256 availableLiquidity = IERC20(asset).balanceOf(address(this));
        if (availableLiquidity < amount) revert InsufficientLiquidity();

        (,, uint256 availableBorrow,) = getUserAccountData(onBehalfOf);
        uint256 borrowValue = CollateralManager.assetValue(amount, priceOracle.getAssetPrice(asset));
        if (borrowValue > availableBorrow) revert BorrowExceedsLtv(borrowValue, availableBorrow);

        reserve.totalDebt += amount;
        debtBalances[onBehalfOf][asset] += amount;
        reserve.debtToken.mint(onBehalfOf, amount);

        uint256 borrowRate =
            interestRateModel.calculateBorrowRate(reserve.totalDebt, availableLiquidity - amount);
        IERC20(asset).safeTransfer(msg.sender, amount);
        emit Borrow(asset, onBehalfOf, amount, borrowRate);
    }

    function repay(address asset, uint256 amount, uint256, address onBehalfOf)
        external
        nonReentrant
        returns (uint256)
    {
        ReserveData storage reserve = _activeReserve(asset);
        if (amount == 0) revert ZeroAmount();
        if (onBehalfOf == address(0)) revert ZeroAddress();

        uint256 debt = debtBalances[onBehalfOf][asset];
        if (debt == 0) revert NoDebt();
        uint256 repayAmount = amount > debt ? debt : amount;

        debtBalances[onBehalfOf][asset] = debt - repayAmount;
        reserve.totalDebt -= repayAmount;
        reserve.debtToken.burn(onBehalfOf, repayAmount);

        IERC20(asset).safeTransferFrom(msg.sender, address(this), repayAmount);
        emit Repay(asset, onBehalfOf, msg.sender, repayAmount);
        return repayAmount;
    }

    function liquidationCall(
        address collateral,
        address debt,
        address user,
        uint256 debtToCover,
        bool receiveAToken
    ) external nonReentrant {
        ReserveData storage collateralReserve = _activeReserve(collateral);
        ReserveData storage debtReserve = _activeReserve(debt);
        if (debtToCover == 0) revert ZeroAmount();

        (,,, uint256 healthFactor) = getUserAccountData(user);
        if (healthFactor >= WAD) revert HealthFactorNotLiquidatable(healthFactor);

        uint256 userDebt = debtBalances[user][debt];
        uint256 coverAmount = debtToCover > userDebt ? userDebt : debtToCover;
        if (coverAmount == 0) revert NoDebt();

        uint256 debtPrice = priceOracle.getAssetPrice(debt);
        uint256 collateralPrice = priceOracle.getAssetPrice(collateral);
        uint256 coverValue = CollateralManager.assetValue(coverAmount, debtPrice);
        uint256 collateralToSeize = (coverValue * (BPS + collateralReserve.liquidationBonus) * WAD)
            / (BPS * collateralPrice);
        uint256 userCollateral = collateralBalances[user][collateral];
        if (collateralToSeize > userCollateral) collateralToSeize = userCollateral;

        debtBalances[user][debt] = userDebt - coverAmount;
        debtReserve.totalDebt -= coverAmount;
        debtReserve.debtToken.burn(user, coverAmount);
        collateralBalances[user][collateral] = userCollateral - collateralToSeize;

        IERC20(debt).safeTransferFrom(msg.sender, address(this), coverAmount);
        collateralReserve.aToken.burn(user, collateralToSeize);
        if (receiveAToken) {
            collateralReserve.aToken.mint(msg.sender, collateralToSeize);
            collateralBalances[msg.sender][collateral] += collateralToSeize;
        } else {
            collateralReserve.totalDeposits -= collateralToSeize;
            IERC20(collateral).safeTransfer(msg.sender, collateralToSeize);
        }

        emit LiquidationCall(collateral, debt, user, coverAmount, collateralToSeize, msg.sender);
    }

    function getUserAccountData(address user)
        public
        view
        returns (
            uint256 totalCollateral,
            uint256 totalDebt,
            uint256 availableBorrow,
            uint256 healthFactor
        )
    {
        uint256 weightedLtv;
        uint256 weightedLiquidationThreshold;

        for (uint256 i; i < reserveList.length;) {
            address asset = reserveList[i];
            ReserveData storage reserve = reserves[asset];
            uint256 price = priceOracle.getAssetPrice(asset);

            uint256 collateralValue =
                CollateralManager.assetValue(collateralBalances[user][asset], price);
            uint256 debtValue = CollateralManager.assetValue(debtBalances[user][asset], price);

            totalCollateral += collateralValue;
            totalDebt += debtValue;
            weightedLtv += collateralValue * reserve.ltv;
            weightedLiquidationThreshold += collateralValue * reserve.liquidationThreshold;

            unchecked {
                ++i;
            }
        }

        uint256 averageLtv = totalCollateral == 0 ? 0 : weightedLtv / totalCollateral;
        uint256 averageLiquidationThreshold =
            totalCollateral == 0 ? 0 : weightedLiquidationThreshold / totalCollateral;

        availableBorrow = CollateralManager.availableBorrow(totalCollateral, totalDebt, averageLtv);
        healthFactor =
            CollateralManager.healthFactor(totalCollateral, totalDebt, averageLiquidationThreshold);
    }

    function getReserveTokens(address asset)
        external
        view
        returns (address aToken, address debtToken)
    {
        ReserveData storage reserve = reserves[asset];
        return (address(reserve.aToken), address(reserve.debtToken));
    }

    function getReserves() external view returns (address[] memory) {
        return reserveList;
    }

    function _activeReserve(address asset) internal view returns (ReserveData storage reserve) {
        reserve = reserves[asset];
        if (!reserve.active) revert ReserveNotActive(asset);
    }

    error ZeroAddress();
    error ZeroAmount();
    error ReserveAlreadyExists(address asset);
    error ReserveNotActive(address asset);
    error InsufficientBalance();
    error InsufficientLiquidity();
    error BorrowExceedsLtv(uint256 requestedValue, uint256 availableValue);
    error HealthFactorTooLow(uint256 healthFactor);
    error HealthFactorNotLiquidatable(uint256 healthFactor);
    error NoDebt();
}

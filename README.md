# DeFi Lending Protocol

A portfolio project for building an Ethereum lending and borrowing protocol from scratch. The architecture is inspired by Aave v2, with a focus on deposits, collateralized borrowing, health factor checks, liquidation, oracle validation, and test-driven protocol development.

## Current Baseline

This repository currently includes:

- Foundry smart contract project setup
- `LendingPool` MVP with deposit, withdraw, borrow, repay, and basic liquidation flows
- `AToken` and non-transferable `DebtToken` contracts
- Utilization-based interest rate model
- Collateral manager for LTV, liquidation threshold, and health factor calculations
- Price oracle wrapper with stale price, round, and positive price validation
- Mock ERC20 tokens and mock Chainlink-style price feeds
- Unit, integration, and fuzz tests
- Solidity deployment and market setup scripts
- React frontend scaffold using wagmi and viem

## Commands

Run smart contract commands from the repository root:

```bash
npm run build
npm test
npm run fmt
npm run coverage
```

Run frontend commands from `frontend/`:

```bash
npm install
npm run dev
npm run build
```

## Project Structure

```text
src/              Smart contracts
src/core/         LendingPool, storage, and events
src/tokens/       AToken and DebtToken
src/logic/        InterestRateModel and CollateralManager
src/oracle/       PriceOracle wrapper
src/interfaces/   Contract interfaces
test/             Unit, integration, fuzz tests, and mocks
script/           Forge deployment scripts
frontend/         React frontend scaffold
```

## MVP Limitations

The current `AToken` implementation uses simple 1:1 minting and burning. It does not yet implement scaled balances or rebasing through a reserve income index. The interest rate model is implemented, but interest accrual has not yet been wired into reserve indexes or user balances.

This is intentional for the first milestone: the baseline deposit, borrow, risk, repay, and liquidation flows are tested before adding more complex accounting.

## Suggested Next Steps

1. Add reserve liquidity and borrow indexes.
2. Implement time-based interest accrual.
3. Convert `AToken` and `DebtToken` accounting to scaled balances.
4. Add close factor and richer liquidation rules.
5. Generate frontend contract bindings from Foundry artifacts.
6. Add a subgraph for market and user activity indexing.

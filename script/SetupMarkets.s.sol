// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Script} from "forge-std/Script.sol";
import {LendingPool} from "../src/core/LendingPool.sol";
import {PriceOracle} from "../src/oracle/PriceOracle.sol";
import {IAggregatorV3Interface} from "../src/interfaces/IAggregatorV3Interface.sol";

contract SetupMarkets is Script {
    function run() external {
        uint256 deployerKey = vm.envUint("PRIVATE_KEY");
        LendingPool pool = LendingPool(vm.envAddress("POOL"));
        PriceOracle oracle = PriceOracle(vm.envAddress("ORACLE"));
        address weth = vm.envAddress("WETH");
        address usdc = vm.envAddress("USDC");
        address wethFeed = vm.envAddress("WETH_USD_FEED");
        address usdcFeed = vm.envAddress("USDC_USD_FEED");

        vm.startBroadcast(deployerKey);
        oracle.setFeed(weth, IAggregatorV3Interface(wethFeed));
        oracle.setFeed(usdc, IAggregatorV3Interface(usdcFeed));
        pool.addReserve(weth, "Lending WETH", "aWETH", 7500, 8000, 500);
        pool.addReserve(usdc, "Lending USDC", "aUSDC", 8000, 8500, 500);
        vm.stopBroadcast();
    }
}

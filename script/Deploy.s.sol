// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Script} from "forge-std/Script.sol";
import {LendingPool} from "../src/core/LendingPool.sol";
import {InterestRateModel} from "../src/logic/InterestRateModel.sol";
import {PriceOracle} from "../src/oracle/PriceOracle.sol";

contract Deploy is Script {
    function run()
        external
        returns (PriceOracle oracle, InterestRateModel rateModel, LendingPool pool)
    {
        uint256 deployerKey = vm.envUint("PRIVATE_KEY");
        address deployer = vm.addr(deployerKey);

        vm.startBroadcast(deployerKey);
        oracle = new PriceOracle(deployer);
        rateModel = new InterestRateModel();
        pool = new LendingPool(oracle, rateModel, deployer);
        vm.stopBroadcast();
    }
}

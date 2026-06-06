// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {ERC20} from "@openzeppelin/contracts/token/ERC20/ERC20.sol";

contract DebtToken is ERC20 {
    address public immutable UNDERLYING_ASSET;
    address public immutable POOL;

    constructor(address underlyingAsset, address pool, string memory name_, string memory symbol_)
        ERC20(name_, symbol_)
    {
        UNDERLYING_ASSET = underlyingAsset;
        POOL = pool;
    }

    modifier onlyPool() {
        if (msg.sender != POOL) revert OnlyPool();
        _;
    }

    function mint(address account, uint256 amount) external onlyPool {
        _mint(account, amount);
    }

    function burn(address account, uint256 amount) external onlyPool {
        _burn(account, amount);
    }

    function transfer(address, uint256) public pure override returns (bool) {
        revert DebtTokenNonTransferable();
    }

    function transferFrom(address, address, uint256) public pure override returns (bool) {
        revert DebtTokenNonTransferable();
    }

    error OnlyPool();
    error DebtTokenNonTransferable();
}

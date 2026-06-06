// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

interface IAToken {
    function UNDERLYING_ASSET() external view returns (address);
    function POOL() external view returns (address);
    function mint(address account, uint256 amount) external;
    function burn(address account, uint256 amount) external;
}

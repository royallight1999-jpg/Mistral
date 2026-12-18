// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {IVault} from "./interfaces/IVault.sol";
import {Oracle} from "./Oracle.sol";

/// @title Fixed reference vault.
/// @notice Changes vs `Vault`:
///         1. One shared reentrancy lock guards `withdraw` AND `claim`.
///         2. `claim` zeroes `pendingRewards` BEFORE the payout.
///         3. `withdraw` updates every accounting slot BEFORE the payout, so
///            `Oracle.price()` never observes a dirty state.
contract VaultFixed is IVault {
    mapping(address => uint256) public override balances;
    mapping(address => uint256) public override pendingRewards;
    uint256 public override totalDeposited;

    Oracle public immutable oracle;

    uint256 private unlocked = 1;

    modifier lock() {
        require(unlocked == 1, "reentrant call");
        unlocked = 0;
        _;
        unlocked = 1;
    }

    constructor() {
        oracle = new Oracle(this);
    }

    function deposit() external payable override returns (uint256) {
        require(msg.value > 0, "zero deposit");
        balances[msg.sender] += msg.value;
        totalDeposited += msg.value;
        return msg.value;
    }

    function withdraw(uint256 amount) external override lock {
        uint256 bal = balances[msg.sender];
        require(amount > 0 && amount <= bal, "bad amount");
        balances[msg.sender] = bal - amount;
        totalDeposited -= amount;

        (bool ok, ) = msg.sender.call{value: amount}("");
        require(ok, "eth transfer failed");
    }

    function claim() external override lock {
        uint256 reward = pendingRewards[msg.sender];
        pendingRewards[msg.sender] = 0;

        (bool ok, ) = msg.sender.call{value: reward}("");
        require(ok, "eth transfer failed");
    }

    function liquidate(address who) external override {
        uint256 half = balances[who] / 2;
        if (half == 0) return;
        balances[who] -= half;
        pendingRewards[msg.sender] += half;
    }

    receive() external payable {}
}

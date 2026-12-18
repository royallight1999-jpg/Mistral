// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {IVault} from "./interfaces/IVault.sol";
import {Oracle} from "./Oracle.sol";

/// @title Deliberately vulnerable vault — reference target for the reentrancy lab.
/// @notice Known defects:
///         1. `withdraw` carries a single-function reentrancy guard, but
///            `claim` and `liquidate` share the same accounting and have none.
///         2. `claim` writes `pendingRewards` AFTER the external call, so a
///            reentrant `claim` inside the payout pulls the reward repeatedly
///            (cross-function reentrancy past the `withdraw` guard).
///         3. `withdraw` decrements `totalDeposited` AFTER the payout call, so
///            during the callback `address(this).balance` and `totalDeposited`
///            disagree — any observer of `Oracle.price()` sees a dirty price
///            (read-only reentrancy).
///         Never deploy this. Use `VaultFixed` as the fixed reference.
contract Vault is IVault {
    mapping(address => uint256) public override balances;
    mapping(address => uint256) public override pendingRewards;
    uint256 public override totalDeposited;

    Oracle public immutable oracle;

    mapping(address => bool) private withdrawing;

    constructor() {
        oracle = new Oracle(this);
    }

    function deposit() external payable override returns (uint256) {
        require(msg.value > 0, "zero deposit");
        balances[msg.sender] += msg.value;
        totalDeposited += msg.value;
        return msg.value;
    }

    function withdraw(uint256 amount) external override {
        require(!withdrawing[msg.sender], "reentrant withdraw");
        uint256 bal = balances[msg.sender];
        require(amount > 0 && amount <= bal, "bad amount");
        withdrawing[msg.sender] = true;
        balances[msg.sender] = bal - amount;

        (bool ok, ) = msg.sender.call{value: amount}("");
        require(ok, "eth transfer failed");

        totalDeposited -= amount;
        withdrawing[msg.sender] = false;
    }

    function claim() external override {
        uint256 reward = pendingRewards[msg.sender];
        (bool ok, ) = msg.sender.call{value: reward}("");
        require(ok, "eth transfer failed");
        pendingRewards[msg.sender] = 0;
    }

    function liquidate(address who) external override {
        uint256 half = balances[who] / 2;
        if (half == 0) return;
        balances[who] -= half;
        pendingRewards[msg.sender] += half;
    }

    receive() external payable {}
}

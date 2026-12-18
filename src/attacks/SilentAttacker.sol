// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {IVault} from "../interfaces/IVault.sol";

/// @title Inert reentrant attacker for the invariant suite.
/// @notice Replays `claim` and `withdraw` from its own payout like a real
///         attacker, but its effect must stay inside its own accounting when
///         the vault is properly guarded.
contract SilentAttacker {
    IVault public immutable vault;
    uint256 public strikes;

    constructor(IVault _vault) {
        vault = _vault;
    }

    function fund() external payable {}

    function deposit(uint256 amount) external {
        vault.deposit{value: amount}();
    }

    /// @notice Deposits everything, self-liquidates, then claims — the payout
    ///         reenters through `receive`.
    function attack() external {
        uint256 bal = address(this).balance;
        if (bal == 0) return;
        vault.deposit{value: bal}();
        vault.liquidate(address(this));
        try vault.claim() {} catch {}
    }

    receive() external payable {
        if (msg.value == 0) return;
        strikes++;
        try vault.claim() {} catch {}
        uint256 bal = vault.balances(address(this));
        if (bal > 0) {
            try vault.withdraw(bal) {} catch {}
        }
    }
}

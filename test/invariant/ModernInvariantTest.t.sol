// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Test} from "forge-std/Test.sol";
import {VaultFixed} from "../../src/VaultFixed.sol";
import {IVault} from "../../src/interfaces/IVault.sol";
import {SilentAttacker} from "../../src/attacks/SilentAttacker.sol";
import {ModernHandler} from "./ModernHandler.sol";

/// @notice Stateful invariants over the full accounting surface. Point the
///         handler at the vulnerable `Vault` instead and these fire almost
///         immediately — that failure is the detection signal.
contract ModernInvariantTest is Test {
    VaultFixed internal vault;
    SilentAttacker internal attacker;
    ModernHandler internal handler;
    uint256 internal attackerSeed;

    function setUp() public {
        vault = new VaultFixed();
        attacker = new SilentAttacker(IVault(address(vault)));
        handler = new ModernHandler(IVault(address(vault)), address(attacker));

        attacker.fund{value: 10 ether}();
        attacker.deposit(5 ether);
        attackerSeed = 5 ether;

        targetContract(address(handler));
    }

    /// 1) Recorded accounting must equal real ETH held by the vault.
    function invariant_AccountingMatchesBalance() public view {
        uint256 sum;
        uint256 n = handler.actorsLength();
        for (uint256 i; i < n; ++i) {
            address actor = handler.actorAt(i);
            sum += vault.balances(actor) + vault.pendingRewards(actor);
        }
        assertEq(address(vault).balance, sum, "accounting drift");
    }

    /// 2) No reward can be owed beyond what the vault can actually pay.
    function invariant_NoOverdraft() public view {
        uint256 n = handler.actorsLength();
        for (uint256 i; i < n; ++i) {
            address actor = handler.actorAt(i);
            assertLe(vault.pendingRewards(actor), address(vault).balance, "overdraft");
        }
    }

    /// 3) The attacker must not end up richer than its own funds plus what
    ///    the vault legitimately owes it.
    function invariant_AttackerCannotProfit() public view {
        uint256 owed = vault.balances(address(attacker)) + vault.pendingRewards(address(attacker));
        assertLe(
            address(attacker).balance,
            attackerSeed + owed,
            "attacker profit beyond its own funds"
        );
    }
}

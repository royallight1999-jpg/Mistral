// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Test} from "forge-std/Test.sol";
import {Vault} from "../src/Vault.sol";
import {VaultFixed} from "../src/VaultFixed.sol";
import {IVault} from "../src/interfaces/IVault.sol";
import {CrossFunctionAttacker} from "../src/attacks/CrossFunctionAttacker.sol";

/// @notice The `withdraw` guard is active, yet reentering `claim` from its own
///         payout drains the vault past the guard.
contract CrossFunctionReentrancyTest is Test {
    function test_ClaimReentrancyDrainsVaultPastWithdrawGuard() public {
        Vault vault = new Vault();
        CrossFunctionAttacker attacker = new CrossFunctionAttacker(IVault(address(vault)), 10);

        address victim = makeAddr("victim");
        vm.deal(victim, 20 ether);
        vm.prank(victim);
        vault.deposit{value: 20 ether}();

        vm.deal(address(attacker), 10 ether);
        attacker.deposit(10 ether);
        attacker.seedReward();
        attacker.strike();

        assertEq(address(vault).balance, 0, "vault not drained");
        assertEq(address(attacker).balance, 30 ether, "attacker did not take victim funds");
        assertEq(vault.pendingRewards(address(attacker)), 0, "rewards not zeroed");
        assertEq(vault.balances(address(victim)), 20 ether, "victim accounting untouched");
    }

    function test_FixedVaultResistsClaimReentrancy() public {
        VaultFixed vault = new VaultFixed();
        CrossFunctionAttacker attacker = new CrossFunctionAttacker(IVault(address(vault)), 10);

        address victim = makeAddr("victim");
        vm.deal(victim, 20 ether);
        vm.prank(victim);
        vault.deposit{value: 20 ether}();

        vm.deal(address(attacker), 10 ether);
        attacker.deposit(10 ether);
        attacker.seedReward();
        attacker.strike();

        assertEq(address(vault).balance, 25 ether, "vault balance wrong");
        assertEq(address(attacker).balance, 5 ether, "attacker took extra funds");
        assertEq(vault.pendingRewards(address(attacker)), 0, "rewards not zeroed");
        assertEq(vault.balances(address(victim)), 20 ether, "victim balance wrong");
    }
}

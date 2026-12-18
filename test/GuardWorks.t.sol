// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Test} from "forge-std/Test.sol";
import {Vault} from "../src/Vault.sol";
import {VaultFixed} from "../src/VaultFixed.sol";
import {IVault} from "../src/interfaces/IVault.sol";
import {ReentryProbe} from "../src/attacks/ReentryProbe.sol";

/// @notice Proves the single-function guard on `withdraw` works — and by
///         itself protects nothing else.
contract GuardWorksTest is Test {
    function test_SingleFunctionGuardBlocksReentry() public {
        Vault vault = new Vault();
        ReentryProbe probe = new ReentryProbe(IVault(address(vault)));
        vm.deal(address(probe), 10 ether);
        probe.deposit(10 ether);
        probe.withdrawAll();

        assertEq(probe.attempts(), 1, "payout not received");
        assertEq(probe.succeeded(), 0, "guard failed");
        assertEq(probe.lastReason(), "reentrant withdraw");
        assertEq(vault.balances(address(probe)), 0, "accounting not settled");
    }

    function test_FixedVaultAlsoBlocksReentry() public {
        VaultFixed vault = new VaultFixed();
        ReentryProbe probe = new ReentryProbe(IVault(address(vault)));
        vm.deal(address(probe), 10 ether);
        probe.deposit(10 ether);
        probe.withdrawAll();

        assertEq(probe.attempts(), 1, "payout not received");
        assertEq(probe.succeeded(), 0, "guard failed");
        assertEq(vault.balances(address(probe)), 0, "accounting not settled");
    }
}

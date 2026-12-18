// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Test} from "forge-std/Test.sol";
import {Vault} from "../src/Vault.sol";
import {VaultFixed} from "../src/VaultFixed.sol";
import {Oracle} from "../src/Oracle.sol";
import {IVault} from "../src/interfaces/IVault.sol";
import {ReadOnlyAttacker} from "../src/attacks/ReadOnlyAttacker.sol";

/// @notice While `withdraw` pays out, the vault ETH balance is already lower
///         but `totalDeposited` is not — `Oracle.price()` reports a price that
///         exists in no honest state.
contract ReadOnlyReentrancyTest is Test {
    function test_OraclePriceIsDirtyDuringWithdraw() public {
        Vault vault = new Vault();
        Oracle oracle = vault.oracle();
        ReadOnlyAttacker attacker = new ReadOnlyAttacker(IVault(address(vault)), oracle);

        address victim = makeAddr("victim");
        vm.deal(victim, 10 ether);
        vm.prank(victim);
        vault.deposit{value: 10 ether}();

        vm.deal(address(attacker), 10 ether);
        attacker.deposit(10 ether);

        vm.deal(address(vault), 40 ether);
        attacker.snapshot();
        uint256 honestPrice = (20 ether * 1e18) / 40 ether;
        assertEq(attacker.priceBefore(), honestPrice, "honest price wrong");

        attacker.withdraw(10 ether);
        attacker.snapshotAfter();

        uint256 numerator = 20 ether * 1e18;
        uint256 expectedDirty = numerator / 30 ether;
        assertEq(attacker.dirtyPrice(), expectedDirty, "price inside callback was honest");
        assertTrue(attacker.dirtyPrice() != attacker.priceBefore(), "no dirty read observed");
        assertTrue(attacker.dirtyPrice() != attacker.priceAfter(), "no divergence after settle");
    }

    function test_FixedVaultPriceStaysHonestDuringWithdraw() public {
        VaultFixed vault = new VaultFixed();
        Oracle oracle = vault.oracle();
        ReadOnlyAttacker attacker = new ReadOnlyAttacker(IVault(address(vault)), oracle);

        address victim = makeAddr("victim");
        vm.deal(victim, 10 ether);
        vm.prank(victim);
        vault.deposit{value: 10 ether}();

        vm.deal(address(attacker), 10 ether);
        attacker.deposit(10 ether);

        vm.deal(address(vault), 40 ether);
        attacker.snapshot();
        uint256 honestPrice = (20 ether * 1e18) / 40 ether;
        assertEq(attacker.priceBefore(), honestPrice, "honest price wrong");

        attacker.withdraw(10 ether);
        attacker.snapshotAfter();

        uint256 numerator = 10 ether * 1e18;
        uint256 settledPrice = numerator / 30 ether;
        assertEq(attacker.dirtyPrice(), settledPrice, "fixed vault callback price wrong");
        assertEq(attacker.priceAfter(), settledPrice, "post price wrong");
    }
}

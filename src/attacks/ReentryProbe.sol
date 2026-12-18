// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {IVault} from "../interfaces/IVault.sol";

/// @title Probes the single-function reentrancy guard on `withdraw`.
contract ReentryProbe {
    IVault public immutable vault;
    uint256 public attempts;
    uint256 public succeeded;
    string public lastReason;

    constructor(IVault _vault) {
        vault = _vault;
    }

    function deposit(uint256 amount) external {
        vault.deposit{value: amount}();
    }

    function withdrawAll() external {
        vault.withdraw(vault.balances(address(this)));
    }

    receive() external payable {
        attempts++;
        try vault.withdraw(1) {
            succeeded++;
        } catch Error(string memory reason) {
            lastReason = reason;
        } catch {}
    }
}

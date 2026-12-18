// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {IVault} from "./interfaces/IVault.sol";

/// @title Oracle reading live vault state.
/// @notice price() returns how many deposit units 1 ETH buys, i.e.
///         totalDeposited * 1e18 / vault ETH balance. Any window where the
///         vault ETH balance and totalDeposited disagree makes this price
///         readable in a dirty state (read-only reentrancy surface).
contract Oracle {
    IVault public immutable vault;

    constructor(IVault _vault) {
        vault = _vault;
    }

    function price() external view returns (uint256) {
        uint256 ethBalance = address(vault).balance;
        if (ethBalance == 0) return 0;
        return (vault.totalDeposited() * 1e18) / ethBalance;
    }
}

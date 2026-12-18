// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {MockERC777} from "./mocks/MockERC777.sol";

/// @title Deliberately vulnerable token vault for the ERC-777 hook lab.
/// @notice `withdraw` snapshots the user's recorded deposit into memory, then
///         transfers tokens (firing the sender's `tokensToSend` hook), then
///         writes the STALE memory value back to storage. A hook that
///         reenters `withdraw` gets its full withdrawal recorded twice from
///         the same snapshot — the outer write clobbers the inner update and
///         the pool pays for balances it never held.
contract TokenVault {
    MockERC777 public immutable token;
    mapping(address => uint256) public deposits;

    constructor(MockERC777 _token) {
        token = _token;
    }

    function deposit(uint256 amount) external {
        token.transferFrom(msg.sender, address(this), amount);
        deposits[msg.sender] += amount;
    }

    function withdraw(uint256 amount) external {
        uint256 recorded = deposits[msg.sender];
        require(amount <= recorded, "insufficient deposit");
        token.transfer(msg.sender, amount);
        deposits[msg.sender] = recorded - amount;
    }
}

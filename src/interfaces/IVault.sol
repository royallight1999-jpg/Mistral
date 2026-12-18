// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

interface IVault {
    function balances(address) external view returns (uint256);
    function pendingRewards(address) external view returns (uint256);
    function totalDeposited() external view returns (uint256);

    function deposit() external payable returns (uint256);
    function withdraw(uint256 amount) external;
    function claim() external;
    function liquidate(address who) external;
}

// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

interface IERC777Sender {
    function tokensToSend(
        address operator,
        address from,
        address to,
        uint256 amount,
        bytes calldata userData,
        bytes calldata operatorData
    ) external;
}

interface IERC777Recipient {
    function tokensReceived(
        address operator,
        address from,
        address to,
        uint256 amount,
        bytes calldata userData,
        bytes calldata operatorData
    ) external;
}

/// @title Minimal ERC-777 with active sender hooks.
/// @notice `tokensToSend` fires on the sender before the recipient balance is
///         credited, matching ERC-777 semantics. Contracts that do not
///         implement the hook are skipped.
contract MockERC777 {
    string public constant name = "Mock777";
    string public constant symbol = "M777";

    mapping(address => uint256) private _balances;
    mapping(address => mapping(address => uint256)) public allowance;
    uint256 public totalSupply;

    function balanceOf(address account) external view returns (uint256) {
        return _balances[account];
    }

    function mint(address to, uint256 amount) external {
        _balances[to] += amount;
        totalSupply += amount;
    }

    function approve(address spender, uint256 amount) external returns (bool) {
        allowance[msg.sender][spender] = amount;
        return true;
    }

    function transfer(address to, uint256 amount) external returns (bool) {
        _send(msg.sender, to, amount);
        return true;
    }

    function transferFrom(address from, address to, uint256 amount) external returns (bool) {
        uint256 allowed = allowance[from][msg.sender];
        require(allowed >= amount, "insufficient allowance");
        if (allowed != type(uint256).max) {
            allowance[from][msg.sender] = allowed - amount;
        }
        _send(from, to, amount);
        return true;
    }

    function _send(address from, address to, uint256 amount) internal {
        if (amount == 0) return;
        require(_balances[from] >= amount, "insufficient balance");
        _balances[from] -= amount;
        if (from.code.length > 0) {
            try IERC777Sender(from).tokensToSend(address(this), from, to, amount, "", "") {} catch {}
        }
        if (to.code.length > 0) {
            try IERC777Recipient(to).tokensReceived(address(this), from, to, amount, "", "") {} catch {}
        }
        _balances[to] += amount;
    }
}

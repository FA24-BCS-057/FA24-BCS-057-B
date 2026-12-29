// SPDX-License-Identifier: MIT
pragma solidity ^0.8.28;

import "@openzeppelin/contracts/access/Ownable.sol";
import "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import "@openzeppelin/contracts/token/ERC20/extensions/ERC20Burnable.sol";

/**
 * @title VotexToken (EVT — E-Voting Token)
 * @notice Single-use ERC-20 burnable ballot authorization token modeled directly
 *         on the approved Pakistan E-Voting SRS (`E.VotingToken.sol`).
 *         Owned by the VotexElectionSystem UUPS proxy: mints exactly 1 EVT
 *         upon voter authorization and atomically burns 1 EVT upon sealed ballot cast.
 *         Non-transferable between citizens to prevent vote buying or delegation.
 */
contract VotexToken is ERC20, ERC20Burnable, Ownable {
    error TokenTransferRestricted();

    constructor()
        ERC20("VOTEX E-Voting Token", "EVT")
        Ownable(msg.sender)
    {}

    /// @notice Mints exactly 1 EVT (1e18 base units) to a verified voter.
    function mint(address voter) external onlyOwner {
        _mint(voter, 1 * 10 ** decimals());
    }

    /// @notice Atomically burns `amount` EVT from `from` when casting a ballot.
    function burnFromSystem(address from, uint256 amount) external onlyOwner {
        _burn(from, amount);
    }

    /// @notice Compatibility alias matching the original EVT interface.
    function burn(address from, uint256 amount) external onlyOwner {
        _burn(from, amount);
    }

    /// @dev Prevents peer-to-peer EVT transfers (soulbound per round). Only mint/burn allowed.
    function _update(address from, address to, uint256 value) internal override {
        if (from != address(0) && to != address(0)) {
            revert TokenTransferRestricted();
        }
        super._update(from, to, value);
    }
}

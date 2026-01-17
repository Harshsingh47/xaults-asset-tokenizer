// SPDX-License-Identifier: MIT
pragma solidity ^0.8.23;

import "./AssetToken.sol";
import "@openzeppelin/contracts-upgradeable/utils/PausableUpgradeable.sol";

/**
 * @title AssetToken V2
 * @notice Upgraded version adding pausability functionality
 * @dev Maintains storage layout compatibility with V1
 */
contract AssetTokenV2 is AssetToken, PausableUpgradeable {
    /// @notice Emitted when contract is paused
    event ContractPaused(address indexed by);
    
    /// @notice Emitted when contract is unpaused
    event ContractUnpaused(address indexed by);
    
    /**
     * @notice Initializes V2 specific features
     * @dev Called after upgrade to set up pausable functionality
     */
    function initializeV2() public reinitializer(2) {
        __Pausable_init();
    }
    
    /**
     * @notice Pauses all token transfers
     * @dev Only admin can pause
     */
    function pause() external onlyRole(DEFAULT_ADMIN_ROLE) {
        _pause();
        emit ContractPaused(msg.sender);
    }
    
    /**
     * @notice Unpauses token transfers
     * @dev Only admin can unpause
     */
    function unpause() external onlyRole(DEFAULT_ADMIN_ROLE) {
        _unpause();
        emit ContractUnpaused(msg.sender);
    }
    
    /**
     * @notice Hook that is called before any transfer of tokens
     * @dev Adds pause functionality to transfers
     */
    function _update(
        address from,
        address to,
        uint256 value
    ) internal override whenNotPaused {
        super._update(from, to, value);
    }
    
    /**
     * @notice Returns the version of the contract
     * @return Version string
     */
    function version() public pure override returns (string memory) {
        return "2.0.0";
    }
}
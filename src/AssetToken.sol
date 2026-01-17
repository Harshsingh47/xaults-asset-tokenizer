// SPDX-License-Identifier: MIT
pragma solidity ^0.8.23;

import "@openzeppelin/contracts-upgradeable/token/ERC20/ERC20Upgradeable.sol";
import "@openzeppelin/contracts-upgradeable/access/AccessControlUpgradeable.sol";
import "@openzeppelin/contracts-upgradeable/proxy/utils/UUPSUpgradeable.sol";
import "@openzeppelin/contracts-upgradeable/proxy/utils/Initializable.sol";

/**
 * @title AssetToken V1
 * @notice UUPS upgradeable ERC-20 token representing a tokenized financial asset
 * @dev Implements role-based access control and supply cap
 */
contract AssetToken is 
    Initializable,
    ERC20Upgradeable,
    AccessControlUpgradeable,
    UUPSUpgradeable
{
    /// @notice Role identifier for minters
    bytes32 public constant MINTER_ROLE = keccak256("MINTER_ROLE");
    
    /// @notice Maximum supply cap for the token
    uint256 public maxSupply;
    
    /// @notice Custom error for exceeding max supply
    error MaxSupplyExceeded();
    
    /// @notice Emitted when tokens are minted
    event TokensMinted(address indexed to, uint256 amount);
    
    /// @notice Emitted when max supply is updated
    event MaxSupplyUpdated(uint256 newMaxSupply);
    
    /// @custom:oz-upgrades-unsafe-allow constructor
    constructor() {
        _disableInitializers();
    }
    
    /**
     * @notice Initializes the contract with name, symbol, and max supply
     * @param _name Token name
     * @param _symbol Token symbol
     * @param _maxSupply Maximum token supply
     * @param _admin Address to be granted admin role
     */
    function initialize(
        string memory _name,
        string memory _symbol,
        uint256 _maxSupply,
        address _admin
    ) public initializer {
        __ERC20_init(_name, _symbol);
        __AccessControl_init();
        
        maxSupply = _maxSupply;
        
        _grantRole(DEFAULT_ADMIN_ROLE, _admin);
        _grantRole(MINTER_ROLE, _admin);
        
        emit MaxSupplyUpdated(_maxSupply);
    }
    
    /**
     * @notice Mints new tokens to specified address
     * @param to Address to receive minted tokens
     * @param amount Amount of tokens to mint
     */
    function mint(address to, uint256 amount) external onlyRole(MINTER_ROLE) {
        if (totalSupply() + amount > maxSupply) {
            revert MaxSupplyExceeded();
        }
        
        _mint(to, amount);
        emit TokensMinted(to, amount);
    }
    
    /**
     * @notice Authorizes contract upgrade (UUPS requirement)
     * @param newImplementation Address of new implementation
     */
    function _authorizeUpgrade(address newImplementation) 
        internal 
        override 
        onlyRole(DEFAULT_ADMIN_ROLE) 
    {}
    
    /**
     * @notice Returns the version of the contract
     * @return Version string
     */
    function version() public pure virtual returns (string memory) {
        return "1.0.0";
    }
}
// SPDX-License-Identifier: MIT
pragma solidity ^0.8.23;

import "forge-std/Test.sol";
import "../src/AssetToken.sol";
import "../src/AssetTokenV2.sol";
import "@openzeppelin/contracts/proxy/ERC1967/ERC1967Proxy.sol";

contract AssetTokenTest is Test {
    AssetToken public tokenV1Implementation;
    AssetTokenV2 public tokenV2Implementation;
    ERC1967Proxy public proxy;
    AssetToken public token;
    
    address public admin;
    address public user1;
    address public user2;
    
    uint256 constant MAX_SUPPLY = 1_000_000 * 10**18;
    uint256 constant MINT_AMOUNT = 100 * 10**18;
    
    event TokensMinted(address indexed to, uint256 amount);
    event ContractPaused(address indexed by);
    
    function setUp() public {
        admin = address(this);
        user1 = makeAddr("user1");
        user2 = makeAddr("user2");
        
        // Deploy V1 implementation
        tokenV1Implementation = new AssetToken();
        
        // Prepare initialization data
        bytes memory initData = abi.encodeWithSelector(
            AssetToken.initialize.selector,
            "Xaults Asset Token",
            "XAT",
            MAX_SUPPLY,
            admin
        );
        
        // Deploy proxy pointing to V1
        proxy = new ERC1967Proxy(address(tokenV1Implementation), initData);
        
        // Wrap proxy in AssetToken interface
        token = AssetToken(address(proxy));
    }
    
    function testInitialization() public {
        assertEq(token.name(), "Xaults Asset Token");
        assertEq(token.symbol(), "XAT");
        assertEq(token.maxSupply(), MAX_SUPPLY);
        assertEq(token.totalSupply(), 0);
        assertTrue(token.hasRole(token.DEFAULT_ADMIN_ROLE(), admin));
        assertTrue(token.hasRole(token.MINTER_ROLE(), admin));
    }
    
    function testMintTokens() public {
        vm.expectEmit(true, false, false, true);
        emit TokensMinted(user1, MINT_AMOUNT);
        
        token.mint(user1, MINT_AMOUNT);
        
        assertEq(token.balanceOf(user1), MINT_AMOUNT);
        assertEq(token.totalSupply(), MINT_AMOUNT);
    }
    
    function testMintRevertsWhenNotMinter() public {
        vm.prank(user1);
        vm.expectRevert();
        token.mint(user1, MINT_AMOUNT);
    }
    
    function testMintRevertsWhenExceedingMaxSupply() public {
        vm.expectRevert(AssetToken.MaxSupplyExceeded.selector);
        token.mint(user1, MAX_SUPPLY + 1);
    }
    
    function testTransfer() public {
        token.mint(user1, MINT_AMOUNT);
        
        vm.prank(user1);
        token.transfer(user2, MINT_AMOUNT / 2);
        
        assertEq(token.balanceOf(user1), MINT_AMOUNT / 2);
        assertEq(token.balanceOf(user2), MINT_AMOUNT / 2);
    }
    
    function testVersionV1() public {
        assertEq(token.version(), "1.0.0");
    }
    
    function testUpgradeLifecycle() public {
        // Step 1: Setup - Already done in setUp()
        
        // Step 2: State Check - Mint 100 tokens to user1
        token.mint(user1, MINT_AMOUNT);
        assertEq(token.balanceOf(user1), MINT_AMOUNT);
        
        // Step 3: Upgrade - Deploy V2 and upgrade
        tokenV2Implementation = new AssetTokenV2();
        
        AssetToken(address(proxy)).upgradeToAndCall(
            address(tokenV2Implementation),
            abi.encodeWithSelector(AssetTokenV2.initializeV2.selector)
        );
        
        // Wrap proxy in V2 interface
        AssetTokenV2 tokenV2 = AssetTokenV2(address(proxy));
        
        // Step 4: Persistence Check - Assert balance is still 100
        assertEq(tokenV2.balanceOf(user1), MINT_AMOUNT);
        assertEq(tokenV2.totalSupply(), MINT_AMOUNT);
        assertEq(tokenV2.maxSupply(), MAX_SUPPLY);
        assertEq(tokenV2.version(), "2.0.0");
        
        // Step 5: New Logic Check - Call pause() and assert transfers revert
        vm.expectEmit(true, false, false, false);
        emit ContractPaused(admin);
        tokenV2.pause();
        
        vm.prank(user1);
        vm.expectRevert(abi.encodeWithSignature("EnforcedPause()"));
        tokenV2.transfer(user2, MINT_AMOUNT / 2);
        
        // Verify unpause works
        tokenV2.unpause();
        
        vm.prank(user1);
        tokenV2.transfer(user2, MINT_AMOUNT / 2);
        assertEq(tokenV2.balanceOf(user2), MINT_AMOUNT / 2);
    }
    
    function testOnlyAdminCanUpgrade() public {
        tokenV2Implementation = new AssetTokenV2();
        
        vm.prank(user1);
        vm.expectRevert();
        AssetToken(address(proxy)).upgradeToAndCall(
            address(tokenV2Implementation),
            ""
        );
    }
    
    function testStorageLayoutConsistency() public {
        // Mint tokens and check state
        token.mint(user1, MINT_AMOUNT);
        token.mint(user2, MINT_AMOUNT * 2);
        
        uint256 user1BalanceBefore = token.balanceOf(user1);
        uint256 user2BalanceBefore = token.balanceOf(user2);
        uint256 totalSupplyBefore = token.totalSupply();
        uint256 maxSupplyBefore = token.maxSupply();
        
        // Upgrade to V2
        tokenV2Implementation = new AssetTokenV2();
        token.upgradeToAndCall(
            address(tokenV2Implementation),
            abi.encodeWithSelector(AssetTokenV2.initializeV2.selector)
        );
        
        AssetTokenV2 tokenV2 = AssetTokenV2(address(proxy));
        
        // Verify all storage is preserved
        assertEq(tokenV2.balanceOf(user1), user1BalanceBefore);
        assertEq(tokenV2.balanceOf(user2), user2BalanceBefore);
        assertEq(tokenV2.totalSupply(), totalSupplyBefore);
        assertEq(tokenV2.maxSupply(), maxSupplyBefore);
        assertTrue(tokenV2.hasRole(tokenV2.DEFAULT_ADMIN_ROLE(), admin));
        assertTrue(tokenV2.hasRole(tokenV2.MINTER_ROLE(), admin));
    }
}
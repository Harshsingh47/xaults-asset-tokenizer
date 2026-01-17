// SPDX-License-Identifier: MIT
pragma solidity ^0.8.23;

import "forge-std/Script.sol";
import "../src/AssetToken.sol";
import "../src/AssetTokenV2.sol";
import "@openzeppelin/contracts/proxy/ERC1967/ERC1967Proxy.sol";

contract DeployAssetToken is Script {
    function run() external {
        // Load deployer private key from environment
        // Try with 0x prefix first, fallback to without
        uint256 deployerPrivateKey;
        try vm.envUint("PRIVATE_KEY") returns (uint256 key) {
            deployerPrivateKey = key;
        } catch {
            // If that fails, try reading as string and converting
            string memory pkString = vm.envString("PRIVATE_KEY");
            deployerPrivateKey = vm.parseUint(pkString);
        }
        
        address deployer = vm.addr(deployerPrivateKey);
        
        console.log("Deploying with address:", deployer);
        
        vm.startBroadcast(deployerPrivateKey);
        
        // 1. Deploy the implementation contract
        AssetToken implementation = new AssetToken();
        console.log("AssetToken V1 Implementation deployed at:", address(implementation));
        
        // 2. Prepare initialization data
        uint256 maxSupply = 1_000_000 * 10**18; // 1 million tokens with 18 decimals
        bytes memory initData = abi.encodeWithSelector(
            AssetToken.initialize.selector,
            "Xaults Asset Token",
            "XAT",
            maxSupply,
            deployer // Admin address
        );
        
        // 3. Deploy the ERC1967Proxy
        ERC1967Proxy proxy = new ERC1967Proxy(
            address(implementation),
            initData
        );
        console.log("ERC1967Proxy deployed at:", address(proxy));
        
        // 4. Wrap the proxy in the AssetToken interface
        AssetToken token = AssetToken(address(proxy));
        
        // 5. Verify deployment
        console.log("\n=== Deployment Summary ===");
        console.log("Token Name:", token.name());
        console.log("Token Symbol:", token.symbol());
        console.log("Max Supply:", token.maxSupply());
        console.log("Admin Address:", deployer);
        console.log("Has Admin Role:", token.hasRole(token.DEFAULT_ADMIN_ROLE(), deployer));
        console.log("Has Minter Role:", token.hasRole(token.MINTER_ROLE(), deployer));
        console.log("Version:", token.version());
        
        vm.stopBroadcast();
        
        // Save deployment addresses to file (requires --ffi flag)
        console.log("\n=== Save these addresses ===");
        console.log("PROXY_ADDRESS=", address(proxy));
        console.log("IMPLEMENTATION_ADDRESS=", address(implementation));
        console.log("ADMIN_ADDRESS=", deployer);
    }
}

contract UpgradeToV2 is Script {
    function run() external {
        // Load deployer private key from environment
        uint256 deployerPrivateKey;
        try vm.envUint("PRIVATE_KEY") returns (uint256 key) {
            deployerPrivateKey = key;
        } catch {
            string memory pkString = vm.envString("PRIVATE_KEY");
            deployerPrivateKey = vm.parseUint(pkString);
        }
        
        address proxyAddress = vm.envAddress("PROXY_ADDRESS");
        
        console.log("Upgrading proxy at:", proxyAddress);
        
        vm.startBroadcast(deployerPrivateKey);
        
        // 1. Deploy V2 implementation
        AssetTokenV2 implementationV2 = new AssetTokenV2();
        console.log("AssetToken V2 Implementation deployed at:", address(implementationV2));
        
        // 2. Upgrade the proxy
        AssetToken token = AssetToken(proxyAddress);
        token.upgradeToAndCall(
            address(implementationV2),
            abi.encodeWithSelector(AssetTokenV2.initializeV2.selector)
        );
        
        // 3. Verify upgrade
        AssetTokenV2 tokenV2 = AssetTokenV2(proxyAddress);
        console.log("\n=== Upgrade Summary ===");
        console.log("New Version:", tokenV2.version());
        console.log("Max Supply preserved:", tokenV2.maxSupply());
        console.log("Total Supply preserved:", tokenV2.totalSupply());
        
        vm.stopBroadcast();
        
        console.log("\nUpgrade completed successfully!");
    }
}
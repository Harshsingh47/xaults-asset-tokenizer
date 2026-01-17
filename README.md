# Xaults Asset Tokenizer - UUPS Upgradeable Smart Contract

Upgradeable ERC-20 token using UUPS pattern with role-based minting and pause functionality.

**Live Deployment (Sepolia): Currently deployed on Sepolia**
- Proxy: `0x50f5f1c9C290306F2f20173bf6fb71C96a1494Fb`
- V1: `0xEbf93F0b3b02E73819a14A4825077b321F892BFc`
- V2: `0xABcaa9691d2458b318647c20B2C6071B8b792EDC`

---

## Setup

```bash
# Install dependencies
forge install OpenZeppelin/openzeppelin-contracts-upgradeable
forge install OpenZeppelin/openzeppelin-contracts

# Build
forge build
```

**Configure `foundry.toml`:**
```toml
[profile.default]
solc_version = "0.8.23"
remappings = [
    "@openzeppelin/contracts-upgradeable/=lib/openzeppelin-contracts-upgradeable/contracts/",
    "@openzeppelin/contracts/=lib/openzeppelin-contracts/contracts/"
]
```

---

## Testing

```bash
forge test -vv
```

---

## Deployment

**Set environment: create .env file and add these**
```bash
export PRIVATE_KEY=0xyour_private_key
export SEPOLIA_RPC_URL=https://eth-sepolia.g.alchemy.com/v2/YOUR-API-KEY
```

**Deploy V1:**
```bash
forge script script/Deploy.s.sol:DeployAssetToken \
  --rpc-url $SEPOLIA_RPC_URL \
  --broadcast \
  --verify \
  -vvvv
```

**Upgrade to V2:**
```bash
export PROXY_ADDRESS=0xYourProxyAddress

forge script script/Deploy.s.sol:UpgradeToV2 \
  --rpc-url $SEPOLIA_RPC_URL \
  --broadcast \
  --verify \
  -vvvv
```

---

## Interact with Contract

**Set proxy address:**
```bash
export PROXY=0x50f5f1c9C290306F2f20173bf6fb71C96a1494Fb
```

**Check info:**
```bash
cast call $PROXY "name()" --rpc-url $SEPOLIA_RPC_URL
cast call $PROXY "symbol()" --rpc-url $SEPOLIA_RPC_URL
cast call $PROXY "version()" --rpc-url $SEPOLIA_RPC_URL | cast --to-ascii
cast call $PROXY "totalSupply()" --rpc-url $SEPOLIA_RPC_URL
cast call $PROXY "maxSupply()" --rpc-url $SEPOLIA_RPC_URL
```

**Mint tokens:**
```bash
cast send $PROXY \
  "mint(address,uint256)" \
  0xRecipientAddress \
  100000000000000000000 \
  --rpc-url $SEPOLIA_RPC_URL \
  --private-key $PRIVATE_KEY
```

**Check balance:**
```bash
cast call $PROXY "balanceOf(address)" 0xAddress --rpc-url $SEPOLIA_RPC_URL
```

**Transfer:**
```bash
cast send $PROXY \
  "transfer(address,uint256)" \
  0xRecipient \
  50000000000000000000 \
  --rpc-url $SEPOLIA_RPC_URL \
  --private-key $PRIVATE_KEY
```

**Pause/Unpause (V2):**
```bash
cast send $PROXY "pause()" --rpc-url $SEPOLIA_RPC_URL --private-key $PRIVATE_KEY
cast send $PROXY "unpause()" --rpc-url $SEPOLIA_RPC_URL --private-key $PRIVATE_KEY
```

---

## Storage Layout Verification

```bash
forge inspect src/AssetToken.sol:AssetToken storage-layout --pretty > v1_storage.txt
forge inspect src/AssetTokenV2.sol:AssetTokenV2 storage-layout --pretty > v2_storage.txt
diff v1_storage.txt v2_storage.txt
```

Storage safety ensured through:
- OpenZeppelin storage gaps
- V2 extends V1 (appends new storage)
- Test verification in `testStorageLayoutConsistency()`

---

## Project Structure

```
├── src/
│   ├── AssetToken.sol       # V1
│   └── AssetTokenV2.sol     # V2
├── test/
│   └── AssetToken.t.sol     # Tests
├── script/
│   └── Deploy.s.sol         # Deploy/Upgrade
└── foundry.toml
```

---

**License:** MIT
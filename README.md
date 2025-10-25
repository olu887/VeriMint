# VeriMint

A verifiable NFT minting chain smart contract for the Stacks blockchain that requires proof of asset ownership before minting. VeriMint creates a transparent, on-chain lineage by ensuring each NFT can only be minted by proving ownership of a specific parent asset, preventing duplicate minting and establishing a verifiable chain of provenance.

## Overview

VeriMint implements a unique NFT minting mechanism where users must prove ownership of a parent NFT before they can mint a new VeriMint NFT. Each minted token maintains a permanent record of its parent asset, creating an immutable chain of ownership verification. Once a parent asset is used to mint a VeriMint NFT, it cannot be used again, ensuring one-to-one mapping and preventing double-minting.

## Features

- **Proof-of-Ownership Minting**: Requires users to prove ownership of a parent NFT contract before minting
- **One-Time Asset Use**: Each parent asset can only be used once to mint a VeriMint NFT, preventing duplicate minting
- **Parent Asset Tracking**: Maintains an immutable record of which parent asset was used to mint each token
- **SIP-009 Compliant**: Fully implements the SIP-009 NFT standard for Stacks blockchain
- **Trait-Based Verification**: Uses Clarity traits to work with any SIP-009 compatible NFT contract
- **Customizable Metadata**: Supports both base URI and per-token custom metadata URIs
- **Minting Control**: Contract owner can enable/disable minting as needed
- **Transfer and Burn**: Standard NFT operations including transfers and burning
- **Chain Verification**: Read-only functions to verify the minting chain and parent relationships

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity
- **Clarity Version**: 3
- **Epoch**: Latest
- **Standard**: SIP-009 NFT Standard
- **Contract Name**: VeriMint

### Contract Architecture

The contract uses several key data structures:

1. **NFT Definition**: `verimint-nft` - Non-fungible token with uint identifiers
2. **Token Parent Asset Map**: Tracks parent contract and token ID for each minted NFT
3. **Asset Usage Map**: Prevents reuse of parent assets for multiple mints
4. **Token Metadata Map**: Stores custom metadata URIs per token
5. **State Variables**:
   - `last-token-id`: Counter for minted tokens
   - `minting-enabled`: Global minting toggle
   - `base-uri`: Default metadata base URI

### Error Codes

- `u100` - `err-owner-only`: Caller is not the contract owner
- `u101` - `err-not-token-owner`: Caller is not the token owner
- `u102` - `err-invalid-proof`: Invalid ownership proof provided
- `u103` - `err-already-minted`: Parent asset already used for minting
- `u104` - `err-token-not-found`: Token does not exist
- `u105` - `err-invalid-parent`: Invalid parent asset
- `u106` - `err-minting-disabled`: Minting is currently disabled

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) v1.0.0 or later
- [Node.js](https://nodejs.org/) v14 or later (for testing)
- [Stacks CLI](https://docs.stacks.co/references/stacks-cli) (for deployment)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd VeriMint
```

2. Navigate to the contract directory:
```bash
cd VeriMint_contract
```

3. Install dependencies:
```bash
npm install
```

4. Verify the contract:
```bash
clarinet check
```

5. Run tests (if available):
```bash
clarinet test
```

## Usage Examples

### Minting a VeriMint NFT

To mint a VeriMint NFT, you must own an NFT from a SIP-009 compliant contract:

```clarity
;; Mint with proof of ownership
(contract-call? .VeriMint mint-with-proof
    .parent-nft-contract ;; The parent NFT contract
    u1)                  ;; The token ID you own in the parent contract
```

### Transferring a VeriMint NFT

```clarity
;; Transfer token #5 from sender to recipient
(contract-call? .VeriMint transfer
    u5                                    ;; token-id
    tx-sender                             ;; sender
    'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7) ;; recipient
```

### Burning a VeriMint NFT

```clarity
;; Burn token #3 (only owner can burn)
(contract-call? .VeriMint burn u3)
```

### Setting Custom Token URI

```clarity
;; Set custom metadata URI for token #2
(contract-call? .VeriMint set-token-uri
    u2
    "https://custom-metadata.io/token/2")
```

### Querying Parent Asset Information

```clarity
;; Get the parent asset for token #7
(contract-call? .VeriMint get-parent-asset u7)
;; Returns: (some {parent-contract: principal, parent-token-id: uint})
```

### Checking if an Asset Was Used

```clarity
;; Check if a parent asset has been used for minting
(contract-call? .VeriMint is-asset-used
    .some-nft-contract
    u42)
;; Returns: (ok true) or (ok false)
```

## Contract Functions Documentation

### Public Functions

#### `mint-with-proof`
```clarity
(define-public (mint-with-proof (parent-nft-contract <nft-trait>) (parent-nft-id uint)))
```
Mints a new VeriMint NFT after verifying ownership of a parent asset.

**Parameters:**
- `parent-nft-contract`: The SIP-009 compliant contract principal of the parent NFT
- `parent-nft-id`: The token ID of the parent NFT that the caller owns

**Returns:** `(response uint uint)` - The new token ID on success

**Requirements:**
- Minting must be enabled
- Caller must own the specified parent NFT
- Parent asset must not have been used before

---

#### `transfer`
```clarity
(define-public (transfer (token-id uint) (sender principal) (recipient principal)))
```
Transfers a VeriMint NFT to a new owner (SIP-009 compliant).

**Parameters:**
- `token-id`: The ID of the token to transfer
- `sender`: The current owner (must be tx-sender)
- `recipient`: The new owner

**Returns:** `(response bool uint)`

---

#### `burn`
```clarity
(define-public (burn (token-id uint)))
```
Burns (permanently destroys) a VeriMint NFT.

**Parameters:**
- `token-id`: The ID of the token to burn

**Returns:** `(response bool uint)`

**Requirements:**
- Caller must be the token owner

---

#### `set-token-uri`
```clarity
(define-public (set-token-uri (token-id uint) (uri (string-ascii 256))))
```
Sets a custom metadata URI for a specific token.

**Parameters:**
- `token-id`: The ID of the token
- `uri`: The custom metadata URI (max 256 ASCII characters)

**Returns:** `(response bool uint)`

**Requirements:**
- Caller must be the token owner

---

#### `set-base-uri`
```clarity
(define-public (set-base-uri (new-base-uri (string-ascii 256))))
```
Sets the base URI for all tokens (contract owner only).

**Parameters:**
- `new-base-uri`: The new base URI

**Returns:** `(response bool uint)`

**Requirements:**
- Caller must be the contract owner

---

#### `set-minting-enabled`
```clarity
(define-public (set-minting-enabled (enabled bool)))
```
Enables or disables minting globally (contract owner only).

**Parameters:**
- `enabled`: `true` to enable, `false` to disable

**Returns:** `(response bool uint)`

**Requirements:**
- Caller must be the contract owner

---

### Read-Only Functions

#### `get-last-token-id`
```clarity
(define-read-only (get-last-token-id))
```
Returns the ID of the last minted token.

**Returns:** `(response uint uint)`

---

#### `get-owner`
```clarity
(define-read-only (get-owner (token-id uint)))
```
Returns the owner of a specific token (SIP-009 compliant).

**Parameters:**
- `token-id`: The ID of the token

**Returns:** `(response (optional principal) uint)`

---

#### `get-token-uri`
```clarity
(define-read-only (get-token-uri (token-id uint)))
```
Returns the metadata URI for a specific token. Returns custom URI if set, otherwise returns base URI.

**Parameters:**
- `token-id`: The ID of the token

**Returns:** `(response (optional (string-ascii 256)) uint)`

---

#### `get-parent-asset`
```clarity
(define-read-only (get-parent-asset (token-id uint)))
```
Returns the parent asset information used to mint a specific token.

**Parameters:**
- `token-id`: The ID of the token

**Returns:** `(response (optional {parent-contract: principal, parent-token-id: uint}) uint)`

---

#### `is-asset-used`
```clarity
(define-read-only (is-asset-used (parent-contract principal) (parent-token-id uint)))
```
Checks if a specific parent asset has already been used for minting.

**Parameters:**
- `parent-contract`: The parent NFT contract principal
- `parent-token-id`: The parent NFT token ID

**Returns:** `(response bool uint)`

---

#### `is-minting-enabled`
```clarity
(define-read-only (is-minting-enabled))
```
Returns whether minting is currently enabled.

**Returns:** `(response bool uint)`

---

#### `get-base-uri`
```clarity
(define-read-only (get-base-uri))
```
Returns the base metadata URI.

**Returns:** `(response (string-ascii 256) uint)`

---

#### `verify-mint-chain`
```clarity
(define-read-only (verify-mint-chain (token-id uint)))
```
Verifies that a token has a valid parent asset record.

**Parameters:**
- `token-id`: The token to verify

**Returns:** `(response bool uint)`

---

## Deployment Guide

### Local Deployment (Devnet)

1. Start the local devnet:
```bash
clarinet integrate
```

2. Deploy the contract:
```bash
clarinet deployments apply -p deployments/default.devnet-plan.yaml
```

### Testnet Deployment

1. Configure your testnet settings in `settings/Testnet.toml`

2. Generate a deployment plan:
```bash
clarinet deployment generate --testnet
```

3. Deploy to testnet:
```bash
clarinet deployment apply -p deployments/default.testnet-plan.yaml
```

### Mainnet Deployment

1. Review and update `settings/Mainnet.toml` with production configuration

2. Generate mainnet deployment plan:
```bash
clarinet deployment generate --mainnet
```

3. Carefully review the deployment plan

4. Deploy to mainnet:
```bash
clarinet deployment apply -p deployments/default.mainnet-plan.yaml
```

**Important**: Always test thoroughly on testnet before deploying to mainnet.

## Security Considerations

### Audit Status
This contract has not undergone a formal security audit. Use at your own risk.

### Key Security Features

1. **Ownership Verification**: The contract verifies ownership of parent assets using trait-based calls to parent NFT contracts
2. **Double-Mint Prevention**: The `asset-used-for-minting` map ensures each parent asset can only mint once
3. **Access Control**: Critical functions like `set-base-uri` and `set-minting-enabled` are restricted to the contract owner
4. **Transfer Safety**: Transfer function includes sender verification to prevent unauthorized transfers

### Potential Risks

1. **Parent Contract Dependency**: The security depends on the correct implementation of parent NFT contracts conforming to the nft-trait
2. **Trait Validation**: The contract assumes parent contracts correctly implement the SIP-009 trait functions
3. **Immutable Parent Records**: Parent asset relationships are permanent and cannot be changed once set
4. **Centralization**: Contract owner has control over minting enablement and base URI

### Best Practices

- Only use well-audited, trusted parent NFT contracts for minting
- Verify parent contract implementation before minting
- Contract owner should secure their private keys with hardware wallets
- Consider implementing additional governance mechanisms for production use
- Monitor minting activity for unusual patterns
- Test all edge cases thoroughly on testnet before mainnet deployment

## Development

### Project Structure
```
VeriMint/
├── README.md
└── VeriMint_contract/
    ├── Clarinet.toml
    ├── contracts/
    │   └── VeriMint.clar
    ├── settings/
    │   ├── Devnet.toml
    │   ├── Testnet.toml
    │   └── Mainnet.toml
    └── package.json
```

### Testing

Create test files in `VeriMint_contract/tests/` to verify contract behavior:

```typescript
// Example test structure
import { describe, expect, it } from "vitest";

describe("VeriMint contract tests", () => {
  it("should mint NFT with valid parent asset", () => {
    // Test implementation
  });

  it("should prevent double-minting with same parent", () => {
    // Test implementation
  });
});
```

Run tests:
```bash
clarinet test
```

## Use Cases

- **Proof of Attendance**: Require ownership of event NFTs to mint commemorative NFTs
- **Tiered Memberships**: Create membership levels where higher tiers require proof of lower tier ownership
- **Achievement Chains**: Build progressive achievement systems where each level requires the previous
- **Limited Editions**: Control distribution by requiring ownership of specific qualifying NFTs
- **Community Verification**: Verify community membership before allowing access to exclusive NFT drops
- **Upgrade Mechanisms**: Allow NFT holders to "upgrade" their assets by minting new ones with enhanced features

## Contributing

Contributions are welcome! Please follow these guidelines:

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Add tests for new functionality
5. Ensure all tests pass
6. Submit a pull request with a clear description

## License

This project is released under the MIT License. See LICENSE file for details.

## Support

For questions, issues, or feature requests:
- Open an issue on GitHub
- Review existing documentation
- Check Clarity language documentation: https://docs.stacks.co/clarity

## Acknowledgments

Built on the Stacks blockchain using Clarity smart contract language. Compliant with SIP-009 NFT standard.

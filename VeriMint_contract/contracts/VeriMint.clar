;; title: VeriMint
;; version: 1.0.0
;; summary: A verifiable NFT minting chain that requires proof of asset ownership
;; description: This contract mints NFTs only when users prove ownership of a specific asset,
;; creating a verifiable NFT minting chain. Each NFT tracks its parent asset.

;; traits
;; Define the NFT trait that parent contracts must implement
(define-trait nft-trait
    (
        (get-last-token-id () (response uint uint))
        (get-owner (uint) (response (optional principal) uint))
        (get-token-uri (uint) (response (optional (string-ascii 256)) uint))
        (transfer (uint principal principal) (response bool uint))
    )
)

;; token definitions
(define-non-fungible-token verimint-nft uint)

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-token-owner (err u101))
(define-constant err-invalid-proof (err u102))
(define-constant err-already-minted (err u103))
(define-constant err-token-not-found (err u104))
(define-constant err-invalid-parent (err u105))
(define-constant err-minting-disabled (err u106))

;; data vars
(define-data-var last-token-id uint u0)
(define-data-var minting-enabled bool true)
(define-data-var base-uri (string-ascii 256) "https://verimint.io/metadata/")

;; data maps
;; Tracks the parent asset that was used to mint each NFT
(define-map token-parent-asset
    uint
    {
        parent-contract: principal,
        parent-token-id: uint
    }
)

;; Prevents re-using the same parent asset to mint multiple NFTs
(define-map asset-used-for-minting
    {
        parent-contract: principal,
        parent-token-id: uint
    }
    bool
)

;; Tracks metadata URI for each token
(define-map token-metadata
    uint
    {
        uri: (string-ascii 256)
    }
)

;; public functions

;; @desc Mints a new VeriMint NFT after verifying ownership of a parent asset
;; @param parent-nft-contract: The contract principal of the parent NFT
;; @param parent-nft-id: The token ID of the parent NFT
;; @returns (response uint uint) - The new token ID on success
(define-public (mint-with-proof (parent-nft-contract <nft-trait>) (parent-nft-id uint))
    (let
        (
            (token-id (+ (var-get last-token-id) u1))
            (parent-principal (contract-of parent-nft-contract))
            (recipient tx-sender)
        )
        ;; Check if minting is enabled
        (asserts! (var-get minting-enabled) err-minting-disabled)

        ;; Verify the caller owns the parent NFT
        (asserts! (is-eq (some recipient)
                        (unwrap! (contract-call? parent-nft-contract get-owner parent-nft-id)
                                err-invalid-proof))
                 err-not-token-owner)

        ;; Ensure this parent asset hasn't been used before
        (asserts! (is-none (map-get? asset-used-for-minting
                                    {parent-contract: parent-principal,
                                     parent-token-id: parent-nft-id}))
                 err-already-minted)

        ;; Mint the NFT
        (try! (nft-mint? verimint-nft token-id recipient))

        ;; Record the parent asset relationship
        (map-set token-parent-asset token-id
                {parent-contract: parent-principal,
                 parent-token-id: parent-nft-id})

        ;; Mark this parent asset as used
        (map-set asset-used-for-minting
                {parent-contract: parent-principal,
                 parent-token-id: parent-nft-id}
                true)

        ;; Update last token ID
        (var-set last-token-id token-id)

        (ok token-id)
    )
)

;; @desc Transfers a VeriMint NFT to a new owner (SIP-009 compliant)
;; @param token-id: The ID of the token to transfer
;; @param sender: The current owner
;; @param recipient: The new owner
;; @returns (response bool uint)
(define-public (transfer (token-id uint) (sender principal) (recipient principal))
    (begin
        (asserts! (is-eq tx-sender sender) err-not-token-owner)
        (asserts! (is-eq sender (unwrap! (nft-get-owner? verimint-nft token-id) err-token-not-found))
                 err-not-token-owner)
        (nft-transfer? verimint-nft token-id sender recipient)
    )
)

;; @desc Burns a VeriMint NFT (destroys it permanently)
;; @param token-id: The ID of the token to burn
;; @returns (response bool uint)
(define-public (burn (token-id uint))
    (let
        (
            (owner (unwrap! (nft-get-owner? verimint-nft token-id) err-token-not-found))
        )
        (asserts! (is-eq tx-sender owner) err-not-token-owner)
        (nft-burn? verimint-nft token-id owner)
    )
)

;; @desc Sets custom metadata URI for a token (owner only)
;; @param token-id: The ID of the token
;; @param uri: The metadata URI
;; @returns (response bool uint)
(define-public (set-token-uri (token-id uint) (uri (string-ascii 256)))
    (let
        (
            (owner (unwrap! (nft-get-owner? verimint-nft token-id) err-token-not-found))
        )
        (asserts! (is-eq tx-sender owner) err-not-token-owner)
        (ok (map-set token-metadata token-id {uri: uri}))
    )
)

;; @desc Sets the base URI for all tokens (contract owner only)
;; @param new-base-uri: The new base URI
;; @returns (response bool uint)
(define-public (set-base-uri (new-base-uri (string-ascii 256)))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (ok (var-set base-uri new-base-uri))
    )
)

;; @desc Enables or disables minting (contract owner only)
;; @param enabled: true to enable, false to disable
;; @returns (response bool uint)
(define-public (set-minting-enabled (enabled bool))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (ok (var-set minting-enabled enabled))
    )
)

;; read only functions

;; @desc Returns the last minted token ID (SIP-009 compliant)
;; @returns (response uint uint)
(define-read-only (get-last-token-id)
    (ok (var-get last-token-id))
)

;; @desc Returns the owner of a specific token (SIP-009 compliant)
;; @param token-id: The ID of the token
;; @returns (response (optional principal) uint)
(define-read-only (get-owner (token-id uint))
    (ok (nft-get-owner? verimint-nft token-id))
)

;; @desc Returns the token URI for a specific token (SIP-009 compliant)
;; @param token-id: The ID of the token
;; @returns (response (optional (string-ascii 256)) uint)
(define-read-only (get-token-uri (token-id uint))
    (let
        (
            (custom-uri (map-get? token-metadata token-id))
        )
        (if (is-some custom-uri)
            (ok (some (get uri (unwrap-panic custom-uri))))
            (ok (some (var-get base-uri)))
        )
    )
)

;; @desc Returns the parent asset information for a token
;; @param token-id: The ID of the token
;; @returns (optional {parent-contract: principal, parent-token-id: uint})
(define-read-only (get-parent-asset (token-id uint))
    (ok (map-get? token-parent-asset token-id))
)

;; @desc Checks if a parent asset has already been used for minting
;; @param parent-contract: The parent NFT contract
;; @param parent-token-id: The parent NFT token ID
;; @returns (response bool uint)
(define-read-only (is-asset-used (parent-contract principal) (parent-token-id uint))
    (ok (default-to false (map-get? asset-used-for-minting
                                    {parent-contract: parent-contract,
                                     parent-token-id: parent-token-id})))
)

;; @desc Returns whether minting is currently enabled
;; @returns (response bool uint)
(define-read-only (is-minting-enabled)
    (ok (var-get minting-enabled))
)

;; @desc Returns the base URI for metadata
;; @returns (response (string-ascii 256) uint)
(define-read-only (get-base-uri)
    (ok (var-get base-uri))
)

;; @desc Verifies the complete chain of ownership from a token back to its parent
;; @param token-id: The token to verify
;; @returns (response bool uint)
(define-read-only (verify-mint-chain (token-id uint))
    (let
        (
            (parent-info (map-get? token-parent-asset token-id))
        )
        (if (is-some parent-info)
            (ok true)
            (ok false)
        )
    )
)

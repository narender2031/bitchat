# bitchat — decentralized Bluetooth mesh messenger for iOS and macOS

> [!WARNING]
> Private message and channel features have not received external security review and may contain vulnerabilities. Do not use for sensitive use cases, and do not rely on its security until it has been reviewed. Work in progress. Public local chat (the main feature) has no security concerns.

bitchat is a peer-to-peer messenger that forms an offline-capable mesh over Bluetooth Low Energy (BLE). It needs no servers, accounts, or phone numbers. Devices discover each other, relay messages multi-hop, and optionally store-and-forward for peers that are temporarily offline.

Quick links:
- Technical whitepaper: WHITEPAPER.md
- macOS build guide: BUILD_MACOS.md
- Privacy policy: PRIVACY_POLICY.md
- License: LICENSE

## Features

- Decentralized mesh networking over BLE with automatic discovery and multi-hop relay
- End-to-end encryption
  - Private messages: X25519 key exchange + AES-256-GCM
  - Channels: Argon2id-derived keys + AES-256-GCM
- Channel-based chats with optional passwords and owner controls
- Store & forward caching for temporarily offline peers
- Privacy-first defaults: no accounts, no servers, ephemeral identities by default
- IRC-style interactions: /join, /msg, /who, /channels, /block, etc.
- Message retention controls (owner-enforced for channels)
- iOS and macOS support (native SwiftUI)
- Cover traffic and timing randomization for metadata reduction
- Emergency wipe: triple-tap the logo to clear local state
- Performance optimizations: LZ4 compression, battery-aware duty cycling, optimized Bloom-filter deduplication

## Technical architecture (overview)

High-level responsibilities:
- UI: SwiftUI app and views (bitchat/BitchatApp.swift, Views/)
- ViewModels: ChatViewModel coordinates UI actions and services
- Services: mesh routing, relay, crypto, compression, fragmentation, dedup, caching, battery optimization, notifications

```mermaid
flowchart TD
  A[BitchatApp] --> B[ChatViewModel]
  B --> C{Command Parser}
  C -->|/join, /msg, /who| D[Channel Manager]
  C -->|/save, /pass, /transfer| E[Channel Owner Controls]
  B --> F[Message Composer]
  F --> G[Compression (LZ4)]
  F --> H[Encryption]
  H -->|PM: X25519+AES-GCM| I[Private Message Crypto]
  H -->|Channel: Argon2id+AES-GCM| J[Channel Crypto]
  B --> K[Mesh Router]
  K --> L[Relay Engine]
  L --> M[Binary Protocol]
  M --> N[Fragmentation]
  N --> O[Bluetooth LE Central/Peripheral]
  K --> P[Dedup (Bloom Filter)]
  K --> Q[Store & Forward Cache]
  B --> R[Battery Optimizer]
  subgraph UI
    A
  end
  subgraph ViewModels
    B
  end
  subgraph Services
    D
    E
    F
    G
    H
    I
    J
    K
    L
    M
    N
    P
    Q
    R
  end
```

See WHITEPAPER.md for deeper architecture, routing rules, fragmentation, and protocol details.

## Protocol & networking summary

- Efficient binary protocol with compact headers and message types
- TTL-based routing (default max 7 hops) and loop prevention via message IDs
- Automatic fragmentation for large payloads and reassembly on receipt
- Store-and-forward cache with delivery on reconnect
- BLE transport with each device acting as both central and peripheral

Full specification and rationale: WHITEPAPER.md.

## Repository layout

- bitchat/BitchatApp.swift — SwiftUI app entry point
- bitchat/Views/ — UI views (SwiftUI), including AppInfoView, ContentView, LinkPreviewView
- bitchat/ViewModels/ — ChatViewModel and related state
- bitchat/Services/ — core services
  - BluetoothMeshService.swift (discovery, connections, relay)
  - EncryptionService.swift (PM/channel crypto)
  - DeliveryTracker.swift, MessageRetryService.swift (mesh delivery)
  - MessageRetentionService.swift (channel retention policies)
  - NotificationService.swift
- bitchat/Protocols/ — BinaryProtocol.swift, BitchatProtocol.swift
- bitchat/Utils/ — BatteryOptimizer.swift, CompressionUtil.swift, OptimizedBloomFilter.swift
- bitchat/Info.plist, entitlements: platform configuration
- bitchatShareExtension/ShareViewController.swift — iOS share extension target
- bitchatTests/
  - BinaryProtocolTests.swift
  - BloomFilterTests.swift
  - BitchatMessageTests.swift
  - MessagePaddingTests.swift
  - PasswordProtectedChannelTests.swift
- project.yml — XcodeGen project definition (authoritative for schemes and targets)
- Package.swift — SwiftPM manifest (executable target "bitchat")
- BUILD_MACOS.md — macOS build notes and Justfile overview
- WHITEPAPER.md — deep technical spec
- PRIVACY_POLICY.md — privacy details

## Setup

Prerequisites:
- Xcode (iOS 16+ and macOS 13+ SDKs)
- XcodeGen (brew install xcodegen) for project generation
- A physical device with Bluetooth LE (the simulator cannot exercise BLE)

### iOS and macOS via XcodeGen (recommended)

1) Generate the Xcode project from the repo root (project.yml is in the root):

- xcodegen generate

2) Open the generated project:

- open bitchat.xcodeproj

3) Select a scheme and run on a physical device or BLE-capable Mac:

- Schemes:
  - "bitchat (iOS)"
  - "bitchat (macOS)"

4) iOS code signing and permissions:
- Set your Development Team in the target settings (project.yml default is DEVELOPMENT_TEAM=L3N5LHJD5Y)
- Ensure Info.plist includes Bluetooth usage keys (already configured via project.yml):
  - NSBluetoothAlwaysUsageDescription
  - NSBluetoothPeripheralUsageDescription
- Background modes are enabled for bluetooth-central and bluetooth-peripheral.

Deployment targets: iOS 16.0, macOS 13.0. Default bundle identifier: chat.bitchat (as set in project.yml).

### macOS local workflow with Justfile

The Justfile provides convenience commands that temporarily patch project.yml for local macOS development (disable code signing, change bundle ID, etc.) while preserving the original files. See BUILD_MACOS.md for details.

- just run — build and run the macOS app
- just build — build only
- just clean — restore original files and clean artifacts
- just check — check prerequisites
- just info — show app info and requirements

Notes:
- Requires a BLE-capable Mac
- Uses a temporary bundle identifier and disables signing for local runs
- LaunchScreen.storyboard is excluded from macOS builds by the Justfile patches

### Swift Package Manager notes

Package.swift defines an executable product named "bitchat" with target "bitchat" (path: ./bitchat). You can open the package in Xcode for quick builds:

- open Package.swift

Limitations:
- SwiftPM alone does not model the app’s Info.plist, entitlements, or the share extension. For full app builds (iOS/macOS with UI), prefer the Xcode project generated by XcodeGen.
- Unit tests are wired via the Xcode project schemes.

## Usage

You can chat publicly, join channels, or send private messages. Peers are discovered automatically; messages relay across the mesh.

Common IRC-style commands (short and long forms):
- /j #channel or /join #channel — join or create a channel
- /m @nick message or /msg @nick message — send a private message
- /w or /who — list nearby/connected users
- /channels — list discovered channels
- /block @nick — block a peer
- /block — list blocked peers
- /unblock @nick — unblock a peer
- /clear — clear current chat history from memory
- /pass [password] — set/change channel password (owner only)
- /transfer @nick — transfer channel ownership (owner only)
- /save — toggle mandatory message retention for the channel (owner only)

Examples:
- /j #general
- /m @alice hey there
- /who

Operational notes:
- Messages may take multiple hops; delivery depends on proximity and TTL
- If a recipient is offline, relays can cache and forward later
- Nicknames are local; use favorites to recognize peers across sessions

## Security & privacy

Cryptography (implemented by EncryptionService):
- Private messages: X25519 key exchange, AES-256-GCM encryption
- Channels: Argon2id password-based key derivation, AES-256-GCM encryption
- Digital signatures: Ed25519 for authenticity where applicable
- Forward secrecy: session keys and ephemeral identities where applicable

Privacy properties:
- No accounts, no servers, no persistent identifiers by default
- Ephemeral identities per session with optional favorites
- Cover traffic and timing randomization reduce metadata leakage
- Local-first storage; retention is opt-in or channel-owner-enforced

Important disclaimer:
- Private message and channel security is a work in progress and has not undergone external security review. Do not rely on it for sensitive use cases.

See PRIVACY_POLICY.md and WHITEPAPER.md for details and rationale.

## Performance

- Compression: LZ4 applied to messages above ~100 bytes with entropy checks
- Battery-aware operation: dynamic scan/advertise duty cycle and connection limits
- Deduplication: optimized Bloom filter avoids rebroadcasting duplicates
- Aggregation: small messages may be batched to reduce radio chatter

## Platform compatibility

- Supported targets: iOS 16+ and macOS 13+
- Requires physical hardware with BLE; the simulator cannot exercise BLE
- Protocol is platform-agnostic and documented in WHITEPAPER.md; non-Apple clients (e.g., Android) can interoperate by implementing the same packet formats and crypto

## Troubleshooting & FAQ

- Q: The simulator connects but nothing works.
  - A: The simulator has no BLE; use a physical device or BLE-capable Mac.

- Q: Build fails due to code signing.
  - A: Set your Development Team in Xcode for iOS builds. For macOS local runs, use just run to temporarily disable signing; restore with just clean.

- Q: The app doesn’t see any peers.
  - A: Verify Bluetooth permissions in Settings/System Settings and ensure another device is running bitchat nearby. Keep devices awake initially.

- Q: How do I restore the project after using just run?
  - A: Run just clean to restore the original project files and clean build artifacts.

- Q: Why is message delivery delayed sometimes?
  - A: Mesh delivery depends on proximity, TTL, and power mode. In low power modes, scan windows are reduced.

## Development workflow

- Source of truth: project.yml (XcodeGen)
- Schemes (defined in project.yml):
  - bitchat (iOS): builds bitchat_iOS and bitchatShareExtension; tests via bitchatTests_iOS
  - bitchat (macOS): builds bitchat_macOS; tests via bitchatTests_macOS
- Tests: run from Xcode using the scheme’s Test action; unit tests live under bitchatTests/
- Share extension: target bitchatShareExtension (embedded in iOS app)
- Justfile: patches project.yml during macOS local runs (bundle ID, signing, resources) and restores via just clean

## Contributing

Contributions welcome! Please open an issue first to discuss what you’d like to change.

## License

This project is released into the public domain. See the LICENSE file for details.


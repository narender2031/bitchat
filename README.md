![ChatGPT Image Jul 5, 2025 at 06_07_31 PM](https://github.com/user-attachments/assets/2660f828-49c7-444d-beca-d8b01854667a)
# bitchat

> [!WARNING]
> Private message and channel features have not received external security review and may contain vulnerabilities. Do not use for sensitive use cases, and do not rely on its security until it has been reviewed. Work in progress. Public local chat (the main feature) has no security concerns. 

A decentralized peer-to-peer messaging app that works over Bluetooth mesh networks. No internet required, no servers, no phone numbers. It's the side-groupchat. 

## Contributing

Contributions welcome! Please open an issue first to discuss what you'd like to change.

## License

This project is released into the public domain. See the [LICENSE](LICENSE) file for details.

## Features

- **Decentralized Mesh Network**: Automatic peer discovery and multi-hop message relay over Bluetooth LE
- **End-to-End Encryption**: X25519 key exchange + AES-256-GCM for private messages and channels
- **Channel-Based Chats**: Topic-based group messaging with optional password protection
- **Store & Forward**: Messages cached for offline peers and delivered when they reconnect
- **Privacy First**: No accounts, no phone numbers, no persistent identifiers
- **IRC-Style Commands**: Familiar `/join`, `/msg`, `/who` style interface
- **Message Retention**: Optional channel-wide message saving controlled by channel owners
- **Universal App**: Native support for iOS and macOS
- **Cover Traffic**: Timing obfuscation and dummy messages for enhanced privacy
- **Emergency Wipe**: Triple-tap to instantly clear all data
- **Performance Optimizations**: LZ4 message compression, adaptive battery modes, and optimized networking

## Setup

### Prerequisites

- macOS
  - macOS 13.0+ (Ventura)
  - Xcode (from the Mac App Store)
  - Homebrew (for installing developer tools)
  - XcodeGen (brew install xcodegen)
  - A Mac with Bluetooth Low Energy
- iOS
  - Xcode (latest stable)
  - Apple Developer account (for code signing)
  - A physical iPhone or iPad with Bluetooth enabled
  - Note: The iOS simulator does not support Bluetooth Low Energy; you must run on real hardware.

Bluetooth permissions for both platforms are already defined in project.yml.

### Quick Start

1) Clone the repo

```bash
git clone https://github.com/<your-org>/bitchat.git
cd bitchat
```

2) Run it locally

- macOS (fastest path)
  - Check prerequisites: `just check`
  - Build and run: `just run`
  - When you’re done, restore the workspace: `just clean`

- iOS (on device)
  - Generate the Xcode project: `xcodegen generate`
  - Open the project: `open bitchat.xcodeproj`
  - In Xcode, set your Development Team for the targets (Signing & Capabilities)
  - Select a physical device and run the scheme “bitchat (iOS)”

For deeper macOS specifics and tips, see BUILD_MACOS.md.

### macOS local setup

Use the Justfile automation for a clean, repeatable macOS build that leaves the iOS project configuration intact.

- just check: verifies Xcode, XcodeGen, and basic prerequisites
- just run: generates the project (via XcodeGen), builds the “bitchat (macOS)” scheme, and launches the app
- just dev-run: quick incremental build + run for iteration
- just clean: cleans build artifacts and restores any temporary changes

Notes
- The Justfile applies temporary patches (e.g., hide iOS-only files for a macOS build). These do not alter tracked files permanently and are reverted by just clean.
- Ensure Bluetooth is enabled on your Mac.

See BUILD_MACOS.md for command details and troubleshooting.

### iOS local setup

1) Generate the Xcode project from project.yml using XcodeGen:

```bash
xcodegen generate
```

2) Open the project and configure signing:

```bash
open bitchat.xcodeproj
```

- In Xcode, select the targets and set your Development Team under “Signing & Capabilities”
- Ensure Automatic signing is enabled

3) Select a physical device and run:

- Choose a connected iPhone/iPad
- Build and run the scheme “bitchat (iOS)”

Notes
- Bluetooth LE requires real hardware; the simulator won’t work for BLE features.
- Bluetooth usage permissions and background modes are already defined in project.yml.

### Alternative paths

- Using setup.sh
  - If you don’t have XcodeGen installed, run `./setup.sh` to generate the project when possible or suggest alternatives.
- Using Swift Package Manager
  - You can open Package.swift in Xcode (`open Package.swift`) for exploration. For running the full app, the generated Xcode project is the supported path.
- Manual Xcode setup
  - Advanced fallback: create a new Xcode app and add sources from the bitchat directory, configure Info.plist and signing. This is generally unnecessary if you use XcodeGen.

### Project structure overview

- bitchat/
  - BitchatApp.swift: App entry point
  - Views/: SwiftUI views
  - ViewModels/: State and business logic
  - Services/: Bluetooth mesh, crypto, storage, notifications
  - Protocols/: Packet and protocol definitions
  - Utils/: Performance helpers and utilities
  - Assets.xcassets/: App icons and assets
  - Info.plist: Platform configuration
- bitchatShareExtension/: iOS share extension
- bitchatTests/: Unit tests
- project.yml: XcodeGen project definition (schemes, targets, permissions)
- Justfile: macOS build/run automation
- Package.swift: SPM manifest (for exploration)

### Troubleshooting

- iOS signing errors
  - Set your Development Team in Xcode for all targets and ensure Automatic signing is enabled.
  - Confirm you selected a physical device, not a simulator.
- XcodeGen missing
  - Install with `brew install xcodegen`, or use `./setup.sh`, or open `Package.swift` for exploration.
- macOS build artifacts lingering
  - Run `just clean` to restore the workspace; use `just nuke` if you need a full reset.
- BLE not working
  - Ensure Bluetooth is enabled and you’re using real hardware (Mac or iOS device).

## Usage

### Basic Commands

- `/j #channel` - Join or create a channel
- `/m @name message` - Send a private message
- `/w` - List online users
- `/channels` - Show all discovered channels
- `/block @name` - Block a peer from messaging you
- `/block` - List all blocked peers
- `/unblock @name` - Unblock a peer
- `/clear` - Clear chat messages
- `/pass [password]` - Set/change channel password (owner only)
- `/transfer @name` - Transfer channel ownership
- `/save` - Toggle message retention for channel (owner only)

### Getting Started

1. Launch bitchat on your device
2. Set your nickname (or use the auto-generated one)
3. You'll automatically connect to nearby peers
4. Join a channel with `/j #general` or start chatting in public
5. Messages relay through the mesh network to reach distant peers

### Channel Features

- **Password Protection**: Channel owners can set passwords with `/pass`
- **Message Retention**: Owners can enable mandatory message saving with `/save`
- **@ Mentions**: Use `@nickname` to mention users (with autocomplete)
- **Ownership Transfer**: Pass control to trusted users with `/transfer`

## Security & Privacy

### Encryption
- **Private Messages**: X25519 key exchange + AES-256-GCM encryption
- **Channel Messages**: Argon2id password derivation + AES-256-GCM
- **Digital Signatures**: Ed25519 for message authenticity
- **Forward Secrecy**: New key pairs generated each session

### Privacy Features
- **No Registration**: No accounts, emails, or phone numbers required
- **Ephemeral by Default**: Messages exist only in device memory
- **Cover Traffic**: Random delays and dummy messages prevent traffic analysis
- **Emergency Wipe**: Triple-tap logo to instantly clear all data
- **Local-First**: Works completely offline, no servers involved

## Performance & Efficiency

### Message Compression
- **LZ4 Compression**: Automatic compression for messages >100 bytes
- **30-70% bandwidth savings** on typical text messages
- **Smart compression**: Skips already-compressed data

### Battery Optimization
- **Adaptive Power Modes**: Automatically adjusts based on battery level
  - Performance mode: Full features when charging or >60% battery
  - Balanced mode: Default operation (30-60% battery)
  - Power saver: Reduced scanning when <30% battery
  - Ultra-low power: Emergency mode when <10% battery
- **Background efficiency**: Automatic power saving when app backgrounded
- **Configurable scanning**: Duty cycle adapts to battery state

### Network Efficiency
- **Optimized Bloom filters**: Faster duplicate detection with less memory
- **Message aggregation**: Batches small messages to reduce transmissions
- **Adaptive connection limits**: Adjusts peer connections based on power mode

## Technical Architecture

### Binary Protocol
bitchat uses an efficient binary protocol optimized for Bluetooth LE:
- Compact packet format with 1-byte type field
- TTL-based message routing (max 7 hops)
- Automatic fragmentation for large messages
- Message deduplication via unique IDs

### Mesh Networking
- Each device acts as both client and peripheral
- Automatic peer discovery and connection management
- Store-and-forward for offline message delivery
- Adaptive duty cycling for battery optimization

For detailed protocol documentation, see the [Technical Whitepaper](WHITEPAPER.md).

## Building for Production

1. Set your development team in project settings
2. Configure code signing
3. Archive and distribute through App Store or TestFlight

## Android Compatibility

The protocol is designed to be platform-agnostic. An Android client can be built using:
- Bluetooth LE APIs
- Same packet structure and encryption
- Compatible service/characteristic UUIDs



<!-- Updated: 2026-04-08 - trigger re-index -->

<!-- Updated: 2026-04-09 - trigger v2 re-index -->

<!-- Scheduler test commit 1: 2026-04-10T06:03:28Z -->

<!-- Scheduler test commit 2: 2026-04-10T06:03:30Z -->

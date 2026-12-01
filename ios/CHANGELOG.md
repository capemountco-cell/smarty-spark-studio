# Changelog

All notable changes to the Smarty iOS app are recorded here. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/).

## [Unreleased]

### Added
- Xcode 16 project `Smarty.xcodeproj` (iOS 17+, SwiftUI) with a placeholder root view.
- Local Swift package `SmartyKit` for models, providers and networking.
- `Info.plist` with `NSLocalNetworkUsageDescription`, `NSBonjourServices` (`_hue._tcp`)
  and `NSAllowsLocalNetworking`.
- README with steps to open, sign and run on an iPhone; Xcode `.gitignore`.
- Brand-neutral models `Light`, `Room`, `LightScene`, `DiscoveredHub`, `LightColor`,
  `ColorGamut`, plus `LightError` with user-facing messages and retry hints.
- `LightProvider` protocol; `HueProvider` (CLIP v2) as the first implementation;
  `GenericLEDProvider` stub for a future BLE/generic provider (not implemented).
- `HueBridgeClient` (async/await over URLSession, `hue-application-key` header,
  401/403 → unauthorized, transport failures → bridge unreachable).
- `BridgeTrustDelegate` accepting the bridge certificate only for the paired host,
  with a TODO to pin it.
- Bridge discovery through discovery.meethue.com with manual IP fallback
  (verified via `GET /api/0/config`).
- Pairing via `POST /api` (`devicetype: smarty#iphone`), key stored in the Keychain.
- Reachability from `zigbee_connectivity`, room grouping via owning devices,
  scene activation via `recall.action = active`, sRGB ⇄ xy conversion with
  gamut clamping.
- Unit tests with a mock bridge and sample JSON (no hardware needed).

- GitHub Actions workflow (`.github/workflows/ios.yml`) on macOS 15 that runs the
  SmartyKit tests and packages an unsigned `Smarty-unsigned.ipa` artifact.

### Verified
- CI on macOS 15 / Xcode 16: 53 unit tests pass and the app builds for iOS devices.

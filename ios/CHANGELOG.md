# Changelog

All notable changes to the Smarty iOS app are recorded here. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/).

## [Unreleased]

## [0.4.0] - 2026-12-04

### Changed
- New "functional colour" design. Colour only appears where it means something:
  a light's own colour shows only on its dot, its brightness arc, its slider
  and the glow behind its screen; the glow at the bottom of a screen is the mix
  of what is lit there (no glow when everything is off); white means on,
  selected or the main action; coral only flags a light that isn't responding.
- Dark glass cards, a glass dock (Home, Scenes, Settings) and the Manrope typeface.
- Home: "Lit right now" count with the colours of the lit lights, and room
  tiles with a room switch that glow in their lights' colour.
- New room screen listing that room's lights.
- Light screen laid out like a thermostat: room and power on the left, a large
  brightness percentage, and a brightness arc in the light's colour on the
  right that you can drag. Colour bulbs get White and Colour modes with a
  warm-to-cool slider or a hue slider. A white button turns the light on or off.
- Scenes: room switcher pill, and the active scene shown in white.

### Removed
- The colour pad (replaced by the White and Colour sliders).

## [0.3.0] - 2026-12-03

### Changed
- New look from the approved redesign: warm near-black background, soft
  lamplight glows on cards, thin type, small letter-spaced status labels
  (ON in amber, NOT RESPONDING in coral) and white pill buttons.
- Lowercase "smarty" wordmark with a glowing amber dot.
- Lights and Scenes are now tabs in a floating pill tab bar; Settings is the
  gear at the top of Lights.
- Home opens with an "At home" summary (lights on, active scene, All off).
- Light chips glow in each bulb's real colour.
- Light detail shows brightness as a large ring, with a thin slider, the
  colour pad and new presets.

### Added
- "You're connected" screen after pairing, showing how many lights, rooms and
  scenes were found.

## [0.2.1] - 2026-12-02

### Fixed
- Pair screen no longer bobs up and down: removed the pulsing ring animation,
  which was leaking into the screen's position.

## [0.2.0] - 2026-12-01

### Added
- SwiftUI screens following the approved mockup: Find your bridge (discovery and
  manual IP), Pair (link-button guide), Rooms & Lights, Light detail (power,
  brightness, colour pad and presets; colour hidden for white-only bulbs), Scenes
  and Settings (unpair).
- `@Observable` view models: `AppModel`, `SetupViewModel` and `HomeViewModel`. Controls
  update the screen immediately and roll back if the bridge rejects the change.
- Error banners with Retry, and Pair again for 401/403.
- `MockLightProvider` for previews and view-model tests.

### Verified
- CI on macOS 15 / Xcode 16: 71 unit tests pass and the app builds for iOS devices.

## [0.1.0] - 2026-12-01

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

# Smarty (iOS)

A smart lighting controller for iPhone, written in SwiftUI with Swift
Concurrency, targeting iOS 17+. Phase 1 controls Philips Hue lights through the
official Hue CLIP v2 API on your local network.

> This folder is a native iOS project that lives next to the web app in this
> repository. It does not affect the web build.

## Requirements

- A Mac with **Xcode 16 or newer** (the project uses Xcode 16's folder-synced
  groups, so older Xcode versions cannot open it).
- An iPhone on **iOS 17 or newer**, a USB cable (or Wi-Fi pairing), and a free
  or paid Apple ID for signing.
- A Philips Hue Bridge (v2, square) on the same Wi-Fi network as the iPhone.
  You don't need it to run the unit tests.

## Project layout

```
ios/
├── Smarty.xcodeproj        # open this in Xcode
├── Smarty/                 # app target: SwiftUI views, app entry, Info.plist, assets
└── SmartyKit/              # local Swift package: models, providers, networking, Keychain
    ├── Sources/SmartyKit/
    │   ├── Core/           # brand-neutral models, LightProvider protocol, errors, colour maths
    │   ├── Hue/            # HueBridgeClient, Hue DTOs, discovery, HueProvider
    │   ├── Storage/        # Keychain secret store, saved-bridge store
    │   └── Generic/        # GenericLEDProvider stub (BLE/other brands, not implemented)
    └── Tests/SmartyKitTests/  # unit tests with a mock bridge, no hardware needed
```

All networking and model code lives in `SmartyKit` so it can be tested on its
own and reused when new brands are added. The app target only depends on the
`LightProvider` protocol and the brand-neutral `Light`, `Room` and `LightScene`
types.

## Install the app (no Xcode needed)

Every push that changes `ios/` runs the **iOS build** GitHub Action on a Mac. It
runs the tests and produces `Smarty-unsigned.ipa`, which you can download from the
run's **Artifacts** section.

iOS only installs signed apps. A sideloading tool such as Sideloadly or AltStore
signs the IPA with your Apple ID while it installs it on your iPhone. With a free
Apple ID, the app needs re-signing every 7 days.

After installing: if iOS says the developer isn't trusted, go to **Settings → General
→ VPN & Device Management**, tap your Apple ID and trust it. When Smarty asks for
**Local Network** access, tap **Allow**.

## Open the project in Xcode (optional)

1. Clone the repository on your Mac and switch to this branch:
   ```sh
   git clone https://github.com/<your-account>/smarty-spark-studio.git
   cd smarty-spark-studio
   git checkout <branch-name>
   ```
2. Open the project:
   ```sh
   open ios/Smarty.xcodeproj
   ```
   Xcode resolves the local `SmartyKit` package automatically. It shows up under
   **Package Dependencies** in the navigator.

## Set up signing

1. In the Project navigator, select the **Smarty** project, then the **Smarty**
   target, then the **Signing & Capabilities** tab.
2. Keep **Automatically manage signing** turned on.
3. Under **Team**, pick your Apple ID's team. If none is listed, open
   **Xcode → Settings → Accounts** and add your Apple ID first.
4. Change **Bundle Identifier** from the placeholder `com.example.smarty` to
   something unique to you, for example `com.yourname.smarty`. A free Apple ID
   cannot sign the placeholder.

Signing settings stay on your Mac. Don't commit your team ID if you'd rather keep
it private: revert `DEVELOPMENT_TEAM` in `project.pbxproj` before committing.

## Run on your iPhone

1. Connect the iPhone to the Mac with a cable and unlock it. Tap **Trust** if
   asked.
2. On the iPhone, turn on **Developer Mode**: **Settings → Privacy & Security →
   Developer Mode**, then restart when asked (iOS 16+ requirement).
3. In Xcode's toolbar, choose the **Smarty** scheme and your iPhone as the run
   destination.
4. Press **⌘R** (Product → Run).
5. With a free Apple ID, the first launch is blocked until you trust the
   developer: **Settings → General → VPN & Device Management →** your Apple ID
   **→ Trust**. Then run again.
6. When Smarty first looks for the bridge, iOS asks for **Local Network**
   access. Tap **Allow**, or Smarty can't reach the bridge. If you tapped Don't
   Allow, re-enable it in **Settings → Privacy & Security → Local Network**.

## Run the tests

The tests use a mock bridge, so no Hue hardware is needed.

- **In Xcode:** press **⌘U** with the Smarty scheme selected (it runs the
  `SmartyKitTests` target), or select the `SmartyKit` scheme and press ⌘U.
- **From Terminal** (fastest, no simulator):
  ```sh
  cd ios/SmartyKit
  swift test
  ```
- **On a simulator from Terminal:**
  ```sh
  cd ios/SmartyKit
  xcodebuild test -scheme SmartyKit -destination 'platform=iOS Simulator,name=iPhone 16'
  ```

## How it talks to the Hue Bridge

| Step | Request |
| --- | --- |
| Discovery | `GET https://discovery.meethue.com/`, falling back to a manually entered IP |
| Manual IP check | `GET https://<bridge-ip>/api/0/config` (no key needed; confirms it is a Hue Bridge and reads its ID) |
| Pairing | `POST https://<bridge-ip>/api` with `{"devicetype":"smarty#iphone"}` after the link button is pressed |
| Lights | `GET /clip/v2/resource/light` |
| Reachability | `GET /clip/v2/resource/zigbee_connectivity` |
| Rooms | `GET /clip/v2/resource/room` |
| Scenes | `GET /clip/v2/resource/scene`, activate with `PUT /clip/v2/resource/scene/<id>` `{"recall":{"action":"active"}}` |
| Controls | `PUT /clip/v2/resource/light/<id>` with `on`, `dimming` or `color.xy` |

Every CLIP v2 request sends the `hue-application-key` header. The application
key is stored only in the iOS Keychain (`kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly`),
never in source code or UserDefaults. The bridge's address and ID, which are not
secrets, are kept in UserDefaults so the app can reconnect.

### TLS

The bridge serves HTTPS with a certificate signed by Signify's own CA, which iOS
does not trust. `BridgeTrustDelegate` accepts that certificate **only for the
exact host the app paired with**; every other host (including
`discovery.meethue.com`) goes through normal system validation. There is a
`TODO` to pin the bridge certificate (or validate against the Hue root CA and
check that the certificate's Common Name equals the bridge ID).

## Where the official Hue API differs from the original brief

- **Reachability isn't on the light resource.** CLIP v2 reports it on the
  device's `zigbee_connectivity` service (`connected`, `disconnected`,
  `connectivity_issue`, `unidirectional_incoming`). Smarty fetches it separately
  and matches it to lights through the owning device.
- **Rooms contain devices, not lights.** `room.children` lists devices; each
  light's `owner` is its device. Smarty maps light → device → room.
- **Pairing still uses the v1 endpoint** (`POST /api`), which is the documented
  way to create a CLIP v2 application key. The bridge answers with error type
  `101` until the link button is pressed. Smarty doesn't request
  `generateclientkey` because that key is only needed for Entertainment
  streaming.
- **`setPower`, `setBrightness` and `setColor` need a light ID**, so the
  protocol methods are `setPower(_:lightID:)` and so on.
- **`brightness: 0` doesn't turn a light off** on Hue; it goes to the minimum
  dim level. Use the power toggle to switch off.
- **The scene model is called `LightScene`** to avoid clashing with SwiftUI's
  `Scene` type.
- **discovery.meethue.com is rate-limited.** Smarty shows a clear message on
  HTTP 429 and offers manual entry.

## Privacy and secrets

- No application keys, bridge IPs or team IDs are committed. Docs and test
  fixtures use the documentation-only address `192.0.2.10` and made-up IDs.
- The app talks only to your bridge on the local network, plus the optional
  discovery lookup at `discovery.meethue.com`.

## Fonts

The app bundles the Manrope typeface (`Smarty/Fonts/`), licensed under the SIL
Open Font License 1.1 (see `Smarty/Fonts/OFL.txt`).

## Adding another brand later

Implement `LightProvider` (see `SmartyKit/Sources/SmartyKit/Core/LightProvider.swift`)
and map the brand's data to `Light`, `Room` and `LightScene`. The views and view
models only use the protocol, so they don't change. `GenericLEDProvider` is an
intentionally unimplemented stub showing where a BLE or generic LED provider
would go.

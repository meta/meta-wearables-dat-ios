# Meta Wearables Device Access Toolkit for iOS

[![Swift Package](https://img.shields.io/badge/Swift_Package-1.2.0-brightgreen?logo=swift&logoColor=white)](https://github.com/meta/meta-wearables-dat-ios/tags)
[![Docs](https://img.shields.io/badge/API_Reference-latest-blue?logo=meta)](https://wearables.developer.meta.com/docs/reference/ios_swift/dat/latest)

The Meta Wearables Device Access Toolkit enables developers to utilize Meta's AI glasses to build hands-free wearable experiences into their mobile applications.
By integrating this SDK, developers can reliably connect to Meta's AI glasses and leverage capabilities like video and audio streaming and photo capture.

The Wearables Device Access Toolkit is in developer preview.
Developers can access our SDK and documentation, test on supported AI glasses, and create organizations and release channels to share with test users.

## Documentation & Community

Find our full [developer documentation](https://wearables.developer.meta.com/docs/develop/) on the Wearables Developer Center.

You can find an overview of the Wearables Developer Center [here](https://wearables.developer.meta.com/).
Create an account to stay informed of all updates, report bugs and register your organization.
Set up a project and release channel to share your integration with test users.

For help, discussion about best practices or to suggest feature ideas visit our [discussions forum](https://github.com/meta/meta-wearables-dat-ios/discussions).

See the [changelog](CHANGELOG.md) for the latest updates.

## Including the SDK in your project

The Wearables Device Access Toolkit is distributed as a [Swift Package](https://developer.apple.com/documentation/xcode/swift-packages).

1. In Xcode, select **File** > **Add Package Dependencies...**
1. Search for `https://github.com/meta/meta-wearables-dat-ios` in the top right corner
1. Select `meta-wearables-dat-ios`
1. Set the version to one of the [available versions](https://github.com/meta/meta-wearables-dat-ios/tags)
1. Click **Add Package**
1. Select the target to which you want to add the packages
1. Click **Add Package**

## iOS target configuration checklist

After adding the Swift package products your app uses, verify that your iOS app target includes the native configuration required by your DAT flows.

For registration and app-link handling, add an `MWDAT` dictionary to your app `Info.plist` with the values from your Wearables Developer Center project or release channel:

```xml
<key>MWDAT</key>
<dict>
    <key>AppLinkURLScheme</key>
    <string>your-app-scheme://</string>
    <key>MetaAppID</key>
    <string>your-meta-app-id</string>
    <key>ClientToken</key>
    <string>your-client-token</string>
    <key>TeamID</key>
    <string>your-apple-team-id</string>
</dict>
```

Also register the same app link scheme as a URL type so Meta AI can return users to your app after registration and permission flows:

```xml
<key>CFBundleURLTypes</key>
<array>
    <dict>
        <key>CFBundleTypeRole</key>
        <string>Editor</string>
        <key>CFBundleURLName</key>
        <string>$(PRODUCT_BUNDLE_IDENTIFIER)</string>
        <key>CFBundleURLSchemes</key>
        <array>
            <string>your-app-scheme</string>
        </array>
    </dict>
</array>
```

For local Developer Mode builds, follow the Developer Center guidance for developer-mode credentials. Do not ship release or TestFlight builds with placeholder app IDs or missing release-channel credentials.

Depending on the capabilities your app uses, also verify these iOS target settings:

- `LSApplicationQueriesSchemes` includes `fb-viewapp` so the app can query/open Meta AI during registration and permission flows.
- `UISupportedExternalAccessoryProtocols` includes `com.meta.ar.wearable` for Meta wearable external accessory support.
- `NSBonjourServices` includes the Bonjour service required by your DAT integration. The CameraAccess sample uses `_bonjour._tcp`.
- `NSLocalNetworkUsageDescription` explains why the app needs local network access to find and connect to nearby glasses.
- `NSBluetoothAlwaysUsageDescription` explains why the app needs Bluetooth access.
- `NSMicrophoneUsageDescription` is present if your app records voice or otherwise uses microphone input.
- `NSPhotoLibraryAddUsageDescription` is present if the app saves captured media to the photo library.
- `UIBackgroundModes` includes only the modes your app actually needs. The CameraAccess sample uses `processing`, `bluetooth-central`, `bluetooth-peripheral`, and `external-accessory`.

If you use `MWDATMockDevice`, keep mock-device support limited to debug/internal builds and make the mock-vs-real mode explicit in your build configuration. Release and TestFlight builds intended for real glasses should use real DAT credentials and should not enable mock-device mode.

For Expo, React Native, or other generated iOS projects, make sure these values are produced by your config plugin or native project generation step before building the iOS app.

## Developer Terms

- By using the Wearables Device Access Toolkit, you agree to our [Meta Wearables Developer Terms](https://wearables.developer.meta.com/terms),
  including our [Acceptable Use Policy](https://wearables.developer.meta.com/acceptable-use-policy).
- By enabling Meta integrations, including through this SDK, Meta may collect information about how users' Meta devices communicate with your app.
  Meta will use this information collected in accordance with our [Privacy Policy](https://www.meta.com/legal/privacy-policy/).
- You may limit Meta's access to data from users' devices by following the instructions below.

### Opting out of data collection

To configure analytics settings in your Meta Wearables DAT iOS app, you can modify your app's `Info.plist` file using either of these two methods:

**Method 1:** Using Xcode (Recommended)

1. In Xcode, select your app target in the **Project** navigator
1. Go to the **Info** tab
1. Navigate to **Custom iOS Target Properties**  and find the `MWDAT` key
1. Add a new key under `MWDAT` called `Analytics` of type `Dictionary`
1. Add a new key to the `Analytics` dictionary called `OptOut` of type `Boolean` and set the value to `YES`

**Method 2:** Direct XML editing

Add or modify the following in your `Info.plist` file.

```XML
<key>MWDAT</key>
<dict>
    <key>Analytics</key>
    <dict>
        <key>OptOut</key>
        <true/>
    </dict>
</dict>
```

**Default behavior:** If the `OptOut` key is missing or set to `NO`/`<false/>`, analytics are enabled
(i.e., you are **not** opting out). Set to `YES`/`<true/>` to disable data collection.

**Note:** In other words, this setting controls whether or not you're opting out of analytics:

- `YES`/`<true/>` = Opt out (analytics **disabled**)
- `NO`/`<false/>` = Opt in (analytics **enabled**)

### Crash reporting

The Wearables Device Access Toolkit can capture crashes originating from SDK code, store them locally,
and chain with any existing crash handler your app installs.

Crash reporting is controlled by the analytics opt-out setting:

- **If analytics are enabled** (no `OptOut` or `OptOut = NO`/`<false/>`) → **Crash reporting is enabled**
- **If analytics are disabled** (`OptOut = YES`/`<true/>`) → **Crash reporting is disabled**

Use `MWDAT > Analytics > OptOut` to control both analytics and crash reporting.

## AI-Assisted Development

This repository ships one public DAT knowledge base as a single plugin, plus file-based artifacts for the tools that do not use plugins:

| Tool | Public artifact | Recommended setup |
|------|-----------------|-------------------|
| [Muse Code](https://developer.meta.com/ai/products/muse-code/), [Claude Code](https://docs.anthropic.com/en/docs/claude-code), Codex | `plugins/mwdat-ios/` | Add this GitHub repo as a marketplace, then install `mwdat-ios` |
| [GitHub Copilot](https://github.com/features/copilot) | `.github/copilot-instructions.md` | Auto-loaded by Copilot in VS Code |
| [Cursor](https://cursor.sh/) | `.cursor/rules/*.mdc` | Auto-loaded with glob-based triggers |
| AGENTS.md-compatible tools | `AGENTS.md` | Portable fallback for agents that read `AGENTS.md` |
| MCP-compatible editors | `https://mcp.developer.meta.com/wearables` | Connect as a remote HTTP MCP server; no authentication required |
| MockDevice MCP | `plugins/mwdat-ios/mcp/mockdevice/mockdevice_mcp_server.py` | Registered when you install the plugin in Muse Code, Claude Code, or Codex |

Muse Code, Claude Code, and Codex install from the plugin payload under `plugins/`. Copilot, Cursor, and `AGENTS.md` readers use the native file-based artifacts at repo root.

The two MCP servers do different jobs. The remote server at `mcp.developer.meta.com/wearables` searches the published documentation. The MockDevice MCP runs locally and drives a simulated pair of glasses inside your app, so the assistant can verify its own changes without hardware. It needs Python 3.8+ and nothing else — no pip, uv, or node. Your app must start the MockDevice test server first by calling `startTestServer`; the `CameraAccess` sample does this in a debug build launched with `--ui-testing`. The MockDevice MCP sends nothing off your machine; the mock device events your app already logs record that the MCP drove them, and follow the same analytics opt-out. See the [MockDevice MCP guide](https://wearables.developer.meta.com/docs/develop/dat/ai-assisted-mockdevice-mcp/).

If you're an AI coding agent in a session that's already running, a plugin you install now may not load until the next session. Read [`AGENTS.md`](AGENTS.md) instead: it carries the same guidance as the plugin's skills.

### Muse Code

```bash
muse plugins marketplace add mwdat-ios-marketplace https://github.com/meta/meta-wearables-dat-ios
muse plugins install mwdat-ios@mwdat-ios-marketplace
muse plugins approve mwdat-ios
```

Or use the helper script:

```bash
./install-skills.sh muse
```

Muse Code also reads `AGENTS.md` from your project root with no setup at all.

### Claude Code

```bash
claude plugin marketplace add meta/meta-wearables-dat-ios
claude plugin install mwdat-ios@mwdat-ios-marketplace
```

Or use the helper script:

```bash
./install-skills.sh claude
```

### Codex

```bash
codex plugin marketplace add meta/meta-wearables-dat-ios
codex plugin add mwdat-ios@mwdat-ios-marketplace
```

Or use the helper script:

```bash
./install-skills.sh codex
```

### Other tool installs

Use the installer when you want the repo-native file surfaces for other tools:

```bash
./install-skills.sh copilot   # .github/copilot-instructions.md
./install-skills.sh cursor    # .cursor/rules/*.mdc
./install-skills.sh agents    # AGENTS.md
./install-skills.sh all       # Muse/Claude/Codex when available, plus Copilot/Cursor/AGENTS.md
```

Or run the helper remotely:

```bash
curl -sL https://raw.githubusercontent.com/meta/meta-wearables-dat-ios/main/install-skills.sh | bash
```

### What's included

- **Getting started** — SDK setup, SPM integration, Info.plist configuration
- **Camera streaming** — Stream video frames and capture photos while video is active
- **Audio streaming** — Receive synchronized PCM audio through Camera Stream (experimental; unavailable for production publishing)
- **Camera capture** — Capture standalone high-quality photos with progress and typed errors (experimental; unavailable for production publishing)
- **Display** — Use Display features on the Meta Ray-Ban Display glasses
- **Inputs** — Receive navigation, button, capture, and drag interactions from glasses
- **Motion** — Stream accelerometer, gyroscope, magnetometer, and orientation samples with explicit lifecycle control
- **Speech** — Recognize on-device speech, handle partial/final results, and test with MockDeviceKit
- **Voice Invocations** — Launch or activate an app from Hey Meta and acknowledge each action
- **MockDevice testing** — Test without physical glasses using MockDeviceKit
- **MockDevice MCP** — Drive a simulated device from the assistant to verify changes
- **Session lifecycle** — Device session states, pause/resume, availability
- **Permissions & registration** — App registration, camera permission flows
- **Debugging** — Common issues, Developer Mode, version compatibility
- **Live debugging MCP** — Read-only runtime diagnosis from app-visible DAT events
- **DAT docs MCP** — Connect the hosted docs MCP server and search with `search_dat_docs`
- **Sample app guide** — Building a complete DAT app

For static reference context, point your AI tool at the [llms.txt index](https://wearables.developer.meta.com/llms.txt) and let it follow the links to the page it needs. Installing the plugin registers `https://mcp.developer.meta.com/wearables` for live documentation search in Muse Code, Claude Code, and Codex. Other MCP-compatible editors can connect to that endpoint directly and use `search_dat_docs`. The public docs MCP server does not require authentication; do not configure tokens, OAuth, or custom authorization headers for it.

For hands-free verification, the bundled MockDevice MCP exposes `mock_*` tools that pair a device; set its power, wear, and hinge state; configure the camera feed; simulate capacitive touch, inputs, motion, and speech; set permission results; and read and tap the glasses display. Installing the plugin registers it in Muse Code, Claude Code, and Codex.

## License

See the [LICENSE](LICENSE) file.

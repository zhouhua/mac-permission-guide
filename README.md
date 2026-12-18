# mac-permission-guide

**English** · [简体中文](./README.zh-CN.md)

[Blog](https://zhouhua.site/) · [Interactive demo](https://zhouhua.site/projects/mac-permission-guide) · [Integration guide](https://zhouhua.site/projects/mac-permission-guide#usage) · [crates.io](https://crates.io/crates/mac-permission-guide) · [npm](https://www.npmjs.com/package/mac-permission-guide-react) · [MIT](./LICENSE)

Help people find your macOS app in System Settings. When they click a button, a floating AppKit panel follows the settings window. They drag your app’s icon into the list and turn on the switch themselves. **Only macOS can confirm that access is granted.**

Only Screen Recording is compiled by default. [Choose the appropriate request flow](#request-one-permission-at-a-time) for each additional permission. The native panel works without Tauri or React.

## The guide in System Settings

This screenshot shows the real macOS System Settings window and the native panel in Chinese. Drag the sample app’s icon from the panel at the bottom right into the list above it, then turn on its switch. The Apple Account and the names and icons of existing apps are masked for privacy.

![Screen and System Audio Recording in macOS with the native drag panel below the right edge of the window](./docs/screenshots/settings-recording.webp)

[Try drag and drop in the browser](https://zhouhua.site/projects/mac-permission-guide) · [Read the integration guide (Chinese)](https://zhouhua.site/projects/mac-permission-guide#usage)

<details>
<summary>See the Accessibility panel with System Settings</summary>

![macOS System Settings with the native Accessibility panel beneath the list of apps](./docs/screenshots/settings-accessibility.webp)

</details>

<details>
<summary>See the English panels in Light and Dark Mode</summary>

The sample app is called Atlas. Your app supplies the icon and name on the left.

**Screen Recording · Light Mode**

<img src="./docs/screenshots/recording-en.png" width="442" alt="Atlas screen recording panel with a draggable app icon and a Reveal in Finder button">

**Accessibility · Dark Mode**

<img src="./docs/screenshots/accessibility-en.png" width="442" alt="Atlas accessibility panel prompting the user to drag the app into the list and enable it">

</details>

<details>
<summary>See the browser simulation on the blog</summary>

[![Browser demo in Chinese showing the app icon over the highlighted Screen Recording list with a green plus sign](./docs/screenshots/drag-demo.webp)](https://zhouhua.site/projects/mac-permission-guide)

</details>

## Request one permission at a time

`main` includes 39 identifiers, including different access scopes and Settings shortcuts. The published v0.1.0 only includes Screen Recording and optional Accessibility. There is no universal macOS grant API.

```toml
[dependencies]
mac-permission-guide = { path = "../mac-permission-guide", features = ["camera", "microphone", "settings"] }
```

Enable only the features the host uses. Replace the feature list with `["all-permissions"]` to compile all integrations. This never requests permissions during installation, app launch or enumeration.

```rust
use mac_permission_guide::{Error, Permission, Status};

// AppKit main thread, called only by the camera button.
fn on_camera_click() -> Result<Status, Error> {
    Permission::Camera.request()
}

// Run from a timer on the same thread while a request is pending.
fn check_camera() -> Result<Status, Error> {
    Permission::Camera.status()
}
```

`request()` / `MPGRequest` routes one action. Use `open_settings()` / `MPGOpenSettings` to manage existing access. Poll `status()` / `MPGReadStatus` without blocking the main thread while the state is `requesting` (OS operation) or `guiding` (panel). Recheck when the app regains focus. A request may time out after three minutes. Dismissing a panel cannot cancel an OS prompt.

| State | Meaning |
|---|---|
| `required` | No confirmed grant. Offer an explicit request. |
| `granted` | The requested scope was confirmed. |
| `limited` | Partial access, such as selected photos or write-only calendars when full access was requested. |
| `denied` / `restricted` | The user declined or system policy restricts access. Avoid repeated prompts. |
| `manual` | No generic result. Verify using the real operation in the host. |
| `unsupported` | Unavailable on this platform or OS version. |

### Drag guidance

| Permission | Cargo feature | Verification |
|---|---|---|
| `ScreenRecording` | Default | CoreGraphics screen capture preflight |
| `Accessibility` | `accessibility` | ApplicationServices trust check |
| `InputMonitoring` | `settings` | CoreGraphics event listening preflight |
| `FullDiskAccess` | `settings` | Manual only. The panel closes on dismissal or timeout. |

No private database or protected file is read to guess Full Disk Access. Test from an installed app such as `/Applications/MyApp.app`. Dragging a build from Documents can result in an unrelated file-access prompt. Documents access is not a prerequisite for screen recording.

### System prompts

Run from a bundled app with a bundle identifier. Put a meaningful, localized purpose string for each applicable key in the host’s Info.plist. Missing required strings return `MissingUsageDescription` before launching the prompt. The host supplies signing, sandbox entitlements, hardware and service capabilities. An OS prompt is not guaranteed after a prior decision.

| Permission | Cargo feature | Framework | Info.plist |
|---|---|---|---|
| `Camera` | `camera` | AVFoundation | `NSCameraUsageDescription` |
| `Microphone` | `microphone` | AVFoundation | `NSMicrophoneUsageDescription` |
| `Contacts` | `contacts` | Contacts | `NSContactsUsageDescription` |
| `Photos` / `PhotosAddOnly` | `photos` | Photos (11+) | `NSPhotoLibraryUsageDescription` / `NSPhotoLibraryAddUsageDescription` |
| `Calendars` / `CalendarsWriteOnly` | `calendars` | EventKit | `NSCalendarsFullAccessUsageDescription` / `NSCalendarsWriteOnlyUsageDescription` (14+) |
| `Reminders` | `reminders` | EventKit | `NSRemindersFullAccessUsageDescription` (14+) |
| `SpeechRecognition` | `speech-recognition` | Speech | `NSSpeechRecognitionUsageDescription` |
| `Location` | `location` | CoreLocation (11+) | `NSLocationUsageDescription` |
| `Bluetooth` | `bluetooth` | CoreBluetooth | `NSBluetoothAlwaysUsageDescription` |
| `Notifications` | `notifications` | UserNotifications | — |
| `Focus` | `focus` | Intents (12+) | `NSFocusStatusUsageDescription` |
| `MediaLibrary` | `media-library` | StoreKit (11+) | `NSAppleMusicUsageDescription` |
| `PersonalVoice` | `personal-voice` | AVFAudio (14+) | — |

On macOS 13 and earlier use `NSCalendarsUsageDescription` and `NSRemindersUsageDescription`. Write-only calendar requests return `unsupported` there. Notification checks are asynchronous too. Poll until the result settles. Bluetooth initializes a manager without scanning. Location requests permission without starting location updates.

### Host-specific access and Settings shortcuts

Enable `settings`. The following entries open Settings for review and report `manual`. Exact pane URLs vary by macOS version. If a link opens the parent page, navigate to the category there. The host must perform the actual user-initiated operation to trigger any first-use prompt.

- `FilesAndFolders`, `Documents`, `Desktop`, `Downloads`, `NetworkVolumes`, `RemovableVolumes` share the Files and Folders pane. Use the file picker or access the specific file the user requested. The library never enumerates personal folders.
- `LocalNetwork` requires a real network operation. Configure `NSLocalNetworkUsageDescription` and Bonjour service types where applicable. `SystemAudio` needs the host’s audio capture API. Neither follows from screen recording.
- `Automation` opens the overview. To request Apple Events consent for one running target, call `automation_access(bundle_id, event_class, event_id, ask)` / `MPGAutomationAccess` on a **worker thread**. Use trusted, host-defined identifiers and exact four-byte codes. Pass `false` to check and `true` only after a user action. Supply `NSAppleEventsUsageDescription` and the applicable entitlements. The library does not launch targets or send events.
- `HomeKit`, `Motion`, `Passkeys`, `RemoteDesktop`, `Pasteboard`, `AppData`, `AppManagement`, `DeveloperTools`, `SensitiveContent`, `LoginItems` and `PrivacySecurity` are navigation shortcuts. Specialized services, per-resource permissions and managed policies remain the host’s responsibility.

See [Apple’s privacy controls](https://support.apple.com/guide/mac-help/mchl211c911f/mac), [local network privacy](https://developer.apple.com/documentation/technotes/tn3179-understanding-local-network-privacy) and [EventKit changes](https://developer.apple.com/documentation/technotes/tn3153-adopting-api-changes-for-eventkit-in-ios-macos-and-watchos).

## Language support on `main`

The source on this branch supports Simplified Chinese, Traditional Chinese, English, Japanese, Korean, French, German and Spanish. **These changes are not in the published [v0.1.0](https://github.com/zhouhua/mac-permission-guide/tree/v0.1.0).**

- AppKit reads `NSLocale.preferredLanguages` whenever it creates a panel. The host supplies its own app name and icon.
- React follows the WebView’s `navigator.languages` and responds to `languagechange`. If the WebView uses a different language from macOS, pass the host’s preferred language tag as `locale`.
- Both use the first supported preference and fall back to English. Chinese script tags take priority over the region. For example, `zh-TW` selects Traditional Chinese and `zh-Hans-HK` selects Simplified Chinese.
- Only UI text changes. The status values used across the native bridge stay the same.

## Try the current source

Clone this repository next to your app. In the Rust project, add the local dependency, adjusting the path if necessary.

```toml
[dependencies]
mac-permission-guide = { path = "../mac-permission-guide" }
```

For the optional React adapter, run `npm ci && npm pack` in this repository with Node.js 22.12+ and install the resulting local `.tgz` in your React 18+ app. The ESM entry imports CSS.

### Rust

Call these methods on the AppKit main thread. In a Tauri async command, dispatch with `window.run_on_main_thread`. Only pass `true` in response to a user action.

```rust
use mac_permission_guide::{Error, Permission};

fn screen_recording(open: bool) -> Result<&'static str, Error> {
    let screen = Permission::ScreenRecording;
    let status = if open { screen.open_settings()? } else { screen.status()? };
    Ok(status.as_str())
}
```

- `status()` checks without opening Settings. `dismiss()` ends the guide and leaves the system permission unchanged.
- Add `features = ["accessibility"]` to the dependency to use `Permission::Accessibility`.
- A packaged `.app` with an active event loop provides the draggable file. Outside an app bundle, Screen Recording may fall back to a system prompt.
- Calls from a background thread on macOS return `WrongThread`. Other platforms return `unsupported`. Restrict IPC to trusted windows and built-in permissions. Never accept arbitrary app paths or Settings URLs from the frontend.

### AppKit without Rust

Keep `native/PermissionRequests.inc` beside the implementation. Compile `native/PermissionGuide.m` with ARC and import `native/PermissionGuide.h`. Link AppKit, CoreGraphics, Foundation and QuartzCore. All translations are embedded. To enable Accessibility, define `MPG_ACCESSIBILITY=1` and link ApplicationServices.

Define matching macros for both the app and the implementation. For example, define `MPG_CAMERA=1`, link AVFoundation and call `MPGRequest(MPGCamera)`. Other macros use the Cargo feature name in uppercase with hyphens replaced by underscores and an `MPG_` prefix. `MPG_SETTINGS=1` needs CoreServices. For `MPG_ALL_PERMISSIONS=1` link every framework in the table plus CoreServices and ApplicationServices.

On the main thread, call `MPGOpenSettings(MPGScreenRecording)` from your button handler. Check for `MPGReadStatus(MPGScreenRecording) == MPGGranted` when your app becomes active again.

### React

Provide a stable `PermissionAdapter` from your host. Map `status()`, `request()` and `openSettings()` to the native check, request and settings methods. Resolve each promise with the status string and reject errors. Omitting `request` preserves the original Settings-only action. Passing `null` hides the row.

```tsx
import { PermissionRow, usePermissionGuide, type PermissionAdapter } from 'mac-permission-guide-react'

function RecordingAccess({ adapter }: { adapter: PermissionAdapter | null }) {
  const guide = usePermissionGuide(adapter)
  return <PermissionRow guide={guide} />
}
```

The default label is Screen Recording. For a camera adapter, use `<PermissionRow guide={cameraGuide} permission="camera" />`. Names match the Rust variants with a lowercase initial. Use `permission="accessibility"` with an Accessibility adapter. This prop selects the label only. The adapter determines the permission. A custom `label` takes precedence. Setting `locale="ja"` overrides the React row only.

The hook refreshes on focus and every 1.5 seconds while guiding or 0.5 seconds while waiting for the OS. Check `guide.status === 'granted'` before using the feature. A failed check gives `unknown`. Retry with `guide.refresh()`. Use `guide.failed` to handle a failed open request.

Customize with `icon`, `actionIcon`, `className` and the CSS variables `--mpg-surface`, `--mpg-accent`, `--mpg-text`, `--mpg-secondary` and `--mpg-success`.

## Published v0.1.0

```sh
cargo add mac-permission-guide@0.1.0
npm install mac-permission-guide-react@0.1.0
```

Install only the parts you need. In this release the panel uses Simplified Chinese or English, and React requires both `locale` (`zh` or `en`) and `label`. For example, use `<PermissionRow guide={guide} locale="en" label="Screen Recording" />`.

## Verification

Run from the repository root on a Mac with Xcode.

```sh
cargo run --locked --example status
cargo test --locked --all-features
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer sh tests/check-panel.sh
npm ci && npm test
sh tests/packages.sh
```

The example reads the current process’s status. Offscreen tests check localized controls, drag data and cleanup. The package test builds isolated consumers. None of these tests change permissions.

Only one guide runs per process. It hides when Settings is not in front and ends on success, dismissal or a timeout of about three minutes. Test actual drops, authentication and restart prompts on your target macOS versions.

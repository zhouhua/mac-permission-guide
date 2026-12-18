# mac-permission-guide

**English** · [简体中文](https://github.com/zhouhua/mac-permission-guide/blob/main/README.zh-CN.md)

[Interactive demo](https://zhouhua.site/projects/mac-permission-guide) · [Integration guide](https://zhouhua.site/projects/mac-permission-guide#usage) · [crates.io](https://crates.io/crates/mac-permission-guide) · [npm](https://www.npmjs.com/package/mac-permission-guide-react) · [MIT](https://github.com/zhouhua/mac-permission-guide/blob/main/LICENSE)

Help people find your macOS app in System Settings. When they click a button, a floating AppKit panel follows the settings window. They drag your app’s icon into the list and turn on the switch themselves. **Only macOS can confirm that access is granted.**

## The guide in System Settings

This screenshot shows the real macOS System Settings window and the native panel in Chinese. Drag the sample app’s icon from the panel at the bottom right into the list above it, then turn on its switch. The Apple Account and the names and icons of existing apps are masked for privacy.

![Screen and System Audio Recording in macOS with the native drag panel below the right edge of the window](https://raw.githubusercontent.com/zhouhua/mac-permission-guide/main/docs/screenshots/settings-recording.webp)

[Try drag and drop in the browser](https://zhouhua.site/projects/mac-permission-guide) · [Read the integration guide (Chinese)](https://zhouhua.site/projects/mac-permission-guide#usage)

<details>
<summary>See the Accessibility panel with System Settings</summary>

![macOS System Settings with the native Accessibility panel beneath the list of apps](https://raw.githubusercontent.com/zhouhua/mac-permission-guide/main/docs/screenshots/settings-accessibility.webp)

</details>

<details>
<summary>See the English panels in Light and Dark Mode</summary>

The sample app is called Atlas. Your app supplies the icon and name on the left.

**Screen Recording · Light Mode**

<img src="https://raw.githubusercontent.com/zhouhua/mac-permission-guide/main/docs/screenshots/recording-en.png" width="442" alt="Atlas screen recording panel with a draggable app icon and a Reveal in Finder button">

**Accessibility · Dark Mode**

<img src="https://raw.githubusercontent.com/zhouhua/mac-permission-guide/main/docs/screenshots/accessibility-en.png" width="442" alt="Atlas accessibility panel prompting the user to drag the app into the list and enable it">

</details>

<details>
<summary>See the browser simulation on the blog</summary>

[![Browser demo in Chinese showing the app icon over the highlighted Screen Recording list with a green plus sign](https://raw.githubusercontent.com/zhouhua/mac-permission-guide/main/docs/screenshots/drag-demo.webp)](https://zhouhua.site/projects/mac-permission-guide)

</details>

## Drag guidance only

The guide supports four settings lists that accept app bundles. The native panel works without Tauri or React.

| Permission | Rust variant | Cargo feature | AppKit macro | React label |
|---|---|---|---|---|
| Screen Recording | `ScreenRecording` | Default | None | `screenRecording` |
| Accessibility | `Accessibility` | `accessibility` | `MPG_ACCESSIBILITY=1` | `accessibility` |
| Input Monitoring | `InputMonitoring` | `input-monitoring` | `MPG_INPUT_MONITORING=1` | `inputMonitoring` |
| Full Disk Access | `FullDiskAccess` | `full-disk-access` | `MPG_FULL_DISK_ACCESS=1` | `fullDiskAccess` |

The first three have system checks that close the panel once access is confirmed. For Full Disk Access, the user closes the panel or it times out. The result returns to `manual`. Verify the intended operation in the host. Neither dropping the app nor closing the panel proves access.

## Language support

The guide supports Simplified Chinese, Traditional Chinese, English, Japanese, Korean, French, German and Spanish.

- AppKit reads `NSLocale.preferredLanguages` whenever it creates a panel. The host supplies its own app name and icon.
- React follows the WebView’s `navigator.languages` and responds to `languagechange`. If the WebView uses a different language from macOS, pass the host’s preferred language tag as `locale`.
- Both use the first supported preference and fall back to English. Chinese script tags take priority over the region. For example, `zh-TW` selects Traditional Chinese and `zh-Hans-HK` selects Simplified Chinese.
- Only UI text changes. The status values used across the native bridge stay the same.

## Installation

Screen Recording is enabled by default. Select the other features your Rust app needs.

```sh
cargo add mac-permission-guide --features accessibility,input-monitoring,full-disk-access
```

For Screen Recording alone, run `cargo add mac-permission-guide`. React 18+ apps can also install the optional adapter. Its ESM entry imports CSS.

```sh
npm install mac-permission-guide-react
```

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
- A packaged `.app` with an active event loop provides the draggable file. Outside an app bundle, `open_settings()` returns `InvalidHost` without opening Settings or requesting permission. Run from Applications to avoid unrelated file-access prompts when dragging builds from Documents.
- Calls from a background thread on macOS return `WrongThread`. Other platforms return `unsupported`. Restrict IPC to trusted windows and built-in permissions. Never accept arbitrary app paths or Settings URLs from the frontend.

### AppKit without Rust

Compile `native/PermissionGuide.m` with ARC and import `native/PermissionGuide.h`. Link AppKit, CoreGraphics, Foundation and QuartzCore. Use the same optional macros in the app and the implementation (see table). Link ApplicationServices when enabling Accessibility.

On the main thread, call `MPGOpenSettings(MPGScreenRecording)` from your button handler. Check for `MPGReadStatus(MPGScreenRecording) == MPGGranted` when your app becomes active again.

### React

Provide a stable `PermissionAdapter` from your host. Its `status()` and `openSettings()` methods return promises for `required`, `guiding`, `granted`, `manual` or `unsupported`. Reject on errors. Passing `null` hides the row.

```tsx
import { PermissionRow, usePermissionGuide, type PermissionAdapter } from 'mac-permission-guide-react'

function RecordingAccess({ adapter }: { adapter: PermissionAdapter | null }) {
  const guide = usePermissionGuide(adapter)
  return <PermissionRow guide={guide} />
}
```

The default label is Screen Recording. Use `permission="accessibility"` with an Accessibility adapter. This prop selects the label only. The adapter determines the permission. A custom `label` takes precedence. Setting `locale="ja"` overrides the React row only.

The hook refreshes on focus and every 1.5 seconds while guiding. Check `guide.status === 'granted'` for detectable permissions. Verify Full Disk Access in the host. A failed check gives `unknown`. Retry with `guide.refresh()`. Use `guide.failed` to handle a failed open request.

Customize with `icon`, `actionIcon`, `className` and the CSS variables `--mpg-surface`, `--mpg-accent`, `--mpg-text`, `--mpg-secondary` and `--mpg-success`.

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

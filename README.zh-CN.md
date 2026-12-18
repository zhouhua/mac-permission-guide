# mac-permission-guide

[English](./README.md) · **简体中文**

[博客首页](https://zhouhua.site/) · [交互演示](https://zhouhua.site/projects/mac-permission-guide) · [接入指南](https://zhouhua.site/projects/mac-permission-guide#usage) · [crates.io](https://crates.io/crates/mac-permission-guide) · [npm](https://www.npmjs.com/package/mac-permission-guide-react) · [MIT 许可](./LICENSE)

让用户在 macOS 系统设置中快速找到你的应用。用户点击按钮后，AppKit 浮条会跟随设置窗口。用户将浮条里的应用图标拖进列表，亲自打开开关。**只有系统检测结果才能确认授权生效。**

默认只编译屏幕录制。[按需申请权限](#按需申请权限)列出了系统弹窗、拖动引导和需宿主配合的入口。原生浮条可以独立使用，无需 Tauri 或 React。

## 系统设置中的引导

下图是 Mac 上的真实系统设置窗口和本库的原生浮条。将窗口右下方的「星图」图标拖到上方的应用列表中，再打开对应的开关。截图已遮挡 Apple 账户和列表中已有应用的名称与图标。

![macOS 录屏与系统录音设置窗口，右下方紧贴着星图的屏幕录制权限引导浮条](./docs/screenshots/settings-recording.webp)

[在博客里试试拖放](https://zhouhua.site/projects/mac-permission-guide) · [查看接入指南](https://zhouhua.site/projects/mac-permission-guide#usage)

<details>
<summary>查看辅助功能引导与系统设置窗口</summary>

![macOS 设备控制和数据访问设置窗口下方的辅助功能权限引导浮条](./docs/screenshots/settings-accessibility.webp)

</details>

<details>
<summary>查看原生浮条细节（浅色与深色模式）</summary>

接入后，浮条左侧会显示你自己应用的图标和名称。

**屏幕录制 · 浅色模式**

<img src="./docs/screenshots/recording-zh.png" width="442" alt="星图的屏幕录制浮条，左侧是可拖动的应用图标，右侧提供在访达中显示应用的入口">

**辅助功能 · 深色模式**

<img src="./docs/screenshots/accessibility-zh.png" width="442" alt="星图的辅助功能浮条，提示将图标拖入列表并打开对应开关">

</details>

<details>
<summary>查看博客交互演示截图（网页模拟）</summary>

[![网页模拟中，星图图标正悬停在屏幕录制列表上方，绿色加号表示可以松开](./docs/screenshots/drag-demo.webp)](https://zhouhua.site/projects/mac-permission-guide)

</details>

## 按需申请权限

`main` 分支有 39 个入口，包含不同访问范围和系统设置快捷入口。已发布的 v0.1.0 仅支持屏幕录制和可选的辅助功能。macOS 没有统一授予全部权限的接口。

```toml
[dependencies]
mac-permission-guide = { path = "../mac-permission-guide", features = ["camera", "microphone", "settings"] }
```

建议只编译应用实际需要的功能。把上面的特性列表替换为 `["all-permissions"]` 可编译全部入口。安装、启动和枚举权限时都不会批量申请。

```rust
use mac_permission_guide::{Error, Permission, Status};

// 仅在用户点击摄像头按钮时，在 AppKit 主线程执行
fn on_camera_click() -> Result<Status, Error> {
    Permission::Camera.request()
}

// 等待期间，通过主线程定时器复查
fn check_camera() -> Result<Status, Error> {
    Permission::Camera.status()
}
```

调用 `request()` / `MPGRequest` 发起单项申请，调用 `open_settings()` / `MPGOpenSettings` 管理已有授权。返回 `requesting` 表示正在等待系统响应，`guiding` 表示浮条正在引导。此时请用定时器调用 `status()` / `MPGReadStatus`，不要阻塞主线程。应用重新获得焦点时也应复查。请求等待约三分钟后可能超时，关闭浮条不会取消系统弹窗。

| 状态 | 如何处理 |
|---|---|
| `required` | 尚未确认授权，可提供申请按钮。 |
| `granted` | 已确认所请求范围的访问权限。 |
| `limited` | 只有部分权限，例如仅可访问选中的照片，或申请日历完整访问后仅获写入权限。 |
| `denied` / `restricted` | 用户拒绝或系统策略限制，避免反复弹窗。 |
| `manual` | 没有通用检测结果，需由宿主通过实际业务操作确认。 |
| `unsupported` | 当前平台或系统版本不支持。 |

### 拖动浮条

| 权限 | Cargo 特性 | 检测方式 |
|---|---|---|
| 屏幕录制 `ScreenRecording` | 默认 | CoreGraphics 录屏预检 |
| 辅助功能 `Accessibility` | `accessibility` | ApplicationServices 信任检查 |
| 输入监控 `InputMonitoring` | `settings` | CoreGraphics 输入事件监听预检 |
| 完全磁盘访问 `FullDiskAccess` | `settings` | 需手动确认。浮条可手动关闭，也会超时关闭。 |

组件不会读取隐私数据库或试探受保护文件来猜测完全磁盘访问状态。建议从“应用程序”目录运行打包好的应用。从“文稿”目录拖动测试构建可能引发单独的文件访问提示，屏幕录制不要求先授权文稿访问。

### 系统弹窗

请使用有 Bundle ID 的 `.app`。在宿主的 Info.plist 中为对应键填写具体的用途说明，并按需本地化。缺少需要的说明时，请求会在调用弹窗前返回 `MissingUsageDescription`。签名、沙盒授权、硬件与服务能力由宿主负责。用户已经做过选择后，系统可能不会再次弹窗。

| 权限 | Cargo 特性 | 框架 | Info.plist |
|---|---|---|---|
| 摄像头 `Camera` | `camera` | AVFoundation | `NSCameraUsageDescription` |
| 麦克风 `Microphone` | `microphone` | AVFoundation | `NSMicrophoneUsageDescription` |
| 联系人 `Contacts` | `contacts` | Contacts | `NSContactsUsageDescription` |
| 照片读写 / 仅添加 `Photos` / `PhotosAddOnly` | `photos` | Photos (11+) | `NSPhotoLibraryUsageDescription` / `NSPhotoLibraryAddUsageDescription` |
| 日历完整访问 / 仅写 `Calendars` / `CalendarsWriteOnly` | `calendars` | EventKit | `NSCalendarsFullAccessUsageDescription` / `NSCalendarsWriteOnlyUsageDescription` (14+) |
| 提醒事项 `Reminders` | `reminders` | EventKit | `NSRemindersFullAccessUsageDescription` (14+) |
| 语音识别 `SpeechRecognition` | `speech-recognition` | Speech | `NSSpeechRecognitionUsageDescription` |
| 定位服务 `Location` | `location` | CoreLocation (11+) | `NSLocationUsageDescription` |
| 蓝牙 `Bluetooth` | `bluetooth` | CoreBluetooth | `NSBluetoothAlwaysUsageDescription` |
| 通知 `Notifications` | `notifications` | UserNotifications | — |
| 专注模式状态 `Focus` | `focus` | Intents (12+) | `NSFocusStatusUsageDescription` |
| 媒体与 Apple Music `MediaLibrary` | `media-library` | StoreKit (11+) | `NSAppleMusicUsageDescription` |
| 个人声音 `PersonalVoice` | `personal-voice` | AVFAudio (14+) | — |

macOS 13 及更早版本使用 `NSCalendarsUsageDescription` 和 `NSRemindersUsageDescription`，仅写日历会返回 `unsupported`。通知的状态查询也是异步的，需要轮询到结果返回。蓝牙只初始化管理器，不扫描设备。定位只发起授权请求，不开始采集位置。

### 宿主触发的访问与设置快捷入口

启用 `settings` 后，下列入口会打开相应设置并返回 `manual`。各版 macOS 的设置链接存在差异，若只打开上级页面，请在其中选择对应分类。需要首次使用才会弹窗的权限，应由宿主在用户操作时触发真实功能。

- `FilesAndFolders`、`Documents`、`Desktop`、`Downloads`、`NetworkVolumes`、`RemovableVolumes` 共用“文件和文件夹”页面。请用文件选择器，或访问用户要求打开的具体文件。组件不会遍历私人目录。
- `LocalNetwork` 需要真实的本地网络操作。按需配置 `NSLocalNetworkUsageDescription` 和 Bonjour 服务类型。`SystemAudio` 需要宿主使用系统音频采集接口。这两项都不能根据屏幕录制权限推断。
- `Automation` 打开自动化列表。要申请针对某个已运行应用的 Apple 事件权限，请在**工作线程**调用 `automation_access(bundle_id, event_class, event_id, ask)` / `MPGAutomationAccess`。目标和四字节事件代码应由宿主指定。传 `false` 仅检查，用户主动操作后才传 `true`。配置 `NSAppleEventsUsageDescription` 及相应的签名权限。组件不会启动目标应用或发送事件。
- `HomeKit`、`Motion`、`Passkeys`、`RemoteDesktop`、`Pasteboard`、`AppData`、`AppManagement`、`DeveloperTools`、`SensitiveContent`、`LoginItems` 和 `PrivacySecurity` 提供设置入口。具体服务的初始化、按资源授权及受管理的策略仍由宿主处理。

参考 Apple 的[隐私与安全设置](https://support.apple.com/zh-cn/guide/mac-help/mchl211c911f/mac)、[本地网络隐私说明](https://developer.apple.com/documentation/technotes/tn3179-understanding-local-network-privacy)和 [EventKit 变更](https://developer.apple.com/documentation/technotes/tn3153-adopting-api-changes-for-eventkit-in-ios-macos-and-watchos)。

## main 分支的语言支持

当前源码支持简体中文、繁体中文、英语、日语、韩语、法语、德语和西班牙语。**已发布的 [v0.1.0](https://github.com/zhouhua/mac-permission-guide/tree/v0.1.0) 尚未包含这些改动。**

- AppKit 每次创建浮条时读取 `NSLocale.preferredLanguages`。应用名称和图标来自宿主应用包。
- React 读取 WebView 的 `navigator.languages`，收到 `languagechange` 事件后更新文案。若 WebView 语言与 macOS 不同，可通过 `locale` 传入宿主的首选语言标签。
- 两层都按首选顺序选取第一个支持的语言，均不匹配时使用英语。中文优先匹配文字体系，再看地区。例如 `zh-TW` 使用繁体，`zh-Hans-HK` 使用简体。
- 翻译只影响界面文案，跨进程传递的权限状态值保持不变。

## 试用当前源码

将本仓库克隆到应用项目的同级目录。在 Rust 工程中添加本地依赖，路径按实际目录调整。

```toml
[dependencies]
mac-permission-guide = { path = "../mac-permission-guide" }
```

如果使用 React 适配层，在本仓库使用 Node.js 22.12+ 运行 `npm ci && npm pack`，再在 React 18+ 工程中安装生成的本地 `.tgz`。ESM 入口会导入 CSS。

### Rust

在 AppKit 主线程调用以下方法。Tauri 的异步命令可通过 `window.run_on_main_thread` 调度。仅在用户主动点击时传入 `true`。

```rust
use mac_permission_guide::{Error, Permission};

fn screen_recording(open: bool) -> Result<&'static str, Error> {
    let screen = Permission::ScreenRecording;
    let status = if open { screen.open_settings()? } else { screen.status()? };
    Ok(status.as_str())
}
```

- `status()` 仅读取状态，不打开设置。`dismiss()` 结束引导，不改变系统授权。
- 在依赖中添加 `features = ["accessibility"]` 后即可使用 `Permission::Accessibility`。
- 请在有事件循环的 `.app` 中体验拖动。未打包时没有可拖动的应用文件，屏幕录制可能退回系统授权提示。
- 在 macOS 后台线程调用会返回 `WrongThread`，其他平台返回 `unsupported`。宿主应限制可调用 IPC 的窗口和权限类型，避免接收前端传入的任意应用路径或系统设置 URL。

### 直接接入 AppKit

把 `native/PermissionRequests.inc` 放在实现文件旁，用 ARC 编译 `native/PermissionGuide.m`，导入 `native/PermissionGuide.h`，链接 AppKit、CoreGraphics、Foundation 和 QuartzCore。翻译已内置，无需单独复制语言资源。启用辅助功能需定义 `MPG_ACCESSIBILITY=1` 并链接 ApplicationServices。

在应用和组件中使用同一组预处理器宏。例如 `MPG_CAMERA=1` 链接 AVFoundation 后可调用 `MPGRequest(MPGCamera)`。其余宏名将 Cargo 特性转成大写、连字符替换为下划线并加上 `MPG_` 前缀。`MPG_SETTINGS=1` 还需链接 CoreServices。使用 `MPG_ALL_PERMISSIONS=1` 时链接上表所有框架、CoreServices 和 ApplicationServices。

在主线程的按钮回调中调用 `MPGOpenSettings(MPGScreenRecording)`。应用再次激活时，检查 `MPGReadStatus(MPGScreenRecording) == MPGGranted`。

### React

宿主提供引用稳定的 `PermissionAdapter`。将 `status()`、`request()`、`openSettings()` 分别映射到原生查询、申请和打开设置方法，返回对应状态字符串的 Promise，出错时拒绝 Promise。省略 `request` 会沿用旧版的设置跳转。传入 `null` 隐藏权限行。

```tsx
import { PermissionRow, usePermissionGuide, type PermissionAdapter } from 'mac-permission-guide-react'

function RecordingAccess({ adapter }: { adapter: PermissionAdapter | null }) {
  const guide = usePermissionGuide(adapter)
  return <PermissionRow guide={guide} />
}
```

默认标题为“屏幕录制权限”。摄像头示例为 `<PermissionRow guide={cameraGuide} permission="camera" />`，其中 `cameraGuide` 绑定摄像头适配器。权限名称使用 Rust 枚举名首字母小写的形式。接入辅助功能时，传入相应的适配器并设置 `permission="accessibility"`。该属性只选择标题，实际操作哪项权限由适配器决定。自定义 `label` 优先于内置标题。`locale="ja"` 仅将 React 权限行切换为日语。

窗口重新获得焦点时组件会刷新状态，引导中每 1.5 秒检查一次，等待系统响应时每 0.5 秒检查一次。使用相应功能前，请确认 `guide.status === 'granted'`。检测失败时状态为 `unknown`，可用 `guide.refresh()` 重试。打开设置失败时可通过 `guide.failed` 提示用户。

可传入 `icon`、`actionIcon` 和 `className`，并用 `--mpg-surface`、`--mpg-accent`、`--mpg-text`、`--mpg-secondary` 和 `--mpg-success` 覆盖颜色。

## 已发布的 v0.1.0

```sh
cargo add mac-permission-guide@0.1.0
npm install mac-permission-guide-react@0.1.0
```

按需安装对应的包。这个版本的浮条支持简体中文和英语，React 需要显式传入 `locale`（`zh` 或 `en`）和 `label`，例如 `<PermissionRow guide={guide} locale="zh" label="屏幕录制权限" />`。

## 验证

在装有 Xcode 的 Mac 上，从仓库根目录运行以下命令。

```sh
cargo run --locked --example status
cargo test --locked --all-features
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer sh tests/check-panel.sh
npm ci && npm test
sh tests/packages.sh
```

示例只读取当前进程的状态。离屏测试检查多语言控件、拖放数据和关闭后的清理。打包测试会创建独立项目验证接入。上述测试均不修改系统权限。

每个进程只保留一个浮条。系统设置不在前台时浮条隐藏。授权生效、点击关闭或约 3 分钟超时后，引导结束。真实拖放、身份确认和重启提示仍需在目标 macOS 版本上实测。

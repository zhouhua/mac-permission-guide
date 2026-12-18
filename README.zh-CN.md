# mac-permission-guide

[English](./README.md) · **简体中文**

[交互演示](https://zhouhua.site/projects/mac-permission-guide) · [接入指南](https://zhouhua.site/projects/mac-permission-guide#usage) · [crates.io](https://crates.io/crates/mac-permission-guide) · [npm](https://www.npmjs.com/package/mac-permission-guide-react) · [MIT 许可](./LICENSE)

让用户在 macOS 系统设置中快速找到你的应用。用户点击按钮后，AppKit 浮条会跟随设置窗口。用户将浮条里的应用图标拖进列表，亲自打开开关。**只有系统检测结果才能确认授权生效。**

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

## 仅支持拖动引导

当前源码只处理下面四种可拖入应用的设置列表。用户负责拖入应用并开启开关。原生浮条可独立使用，不依赖 Tauri 或 React。

| 权限 | Rust 枚举 | Cargo 特性 | AppKit 宏 | React 标题 |
|---|---|---|---|---|
| 屏幕录制 | `ScreenRecording` | 默认 | 无需配置 | `screenRecording` |
| 辅助功能 | `Accessibility` | `accessibility` | `MPG_ACCESSIBILITY=1` | `accessibility` |
| 输入监控 | `InputMonitoring` | `input-monitoring` | `MPG_INPUT_MONITORING=1` | `inputMonitoring` |
| 完全磁盘访问 | `FullDiskAccess` | `full-disk-access` | `MPG_FULL_DISK_ACCESS=1` | `fullDiskAccess` |

前三项可通过系统接口检测，确认授权后浮条自动关闭。完全磁盘访问没有通用检测结果，浮条由用户关闭或超时关闭，随后返回 `manual`。宿主应通过用户发起的实际操作确认所需访问，不能根据拖放或关闭浮条推断授权成功。

**版本说明** 已发布的 v0.1.0 仅提供屏幕录制和可选的辅助功能。输入监控和完全磁盘访问需使用当前源码。若从之前的开发分支迁移，请将 `settings` 或 `all-permissions` 换成上表对应的特性，改用 `open_settings()` / `MPGOpenSettings`。React 适配器只需查询状态和打开设置。

## main 分支的语言支持

当前源码支持简体中文、繁体中文、英语、日语、韩语、法语、德语和西班牙语。**已发布的 [v0.1.0](https://github.com/zhouhua/mac-permission-guide/tree/v0.1.0) 尚未包含这些改动。**

- AppKit 每次创建浮条时读取 `NSLocale.preferredLanguages`。应用名称和图标来自宿主应用包。
- React 读取 WebView 的 `navigator.languages`，收到 `languagechange` 事件后更新文案。若 WebView 语言与 macOS 不同，可通过 `locale` 传入宿主的首选语言标签。
- 两层都按首选顺序选取第一个支持的语言，均不匹配时使用英语。中文优先匹配文字体系，再看地区。例如 `zh-TW` 使用繁体，`zh-Hans-HK` 使用简体。
- 翻译只影响界面文案，跨进程传递的权限状态值保持不变。

## 试用当前源码

将本仓库克隆到应用项目的同级目录。在 Rust 工程中添加本地依赖，路径按实际目录调整。

```toml
[dependencies.mac-permission-guide]
path = "../mac-permission-guide"
features = ["accessibility", "input-monitoring", "full-disk-access"]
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
- 按需删减特性列表，省略 `features` 时只启用屏幕录制。
- 请在有事件循环的 `.app` 中体验拖动。未打包时，`open_settings()` 返回 `InvalidHost`，不会打开设置或触发系统授权弹窗。若测试应用位于“文稿”目录，拖放可能引发单独的文件访问提示，建议从“应用程序”目录启动。
- 在 macOS 后台线程调用会返回 `WrongThread`，其他平台返回 `unsupported`。宿主应限制可调用 IPC 的窗口和权限类型，避免接收前端传入的任意应用路径或系统设置 URL。

### 直接接入 AppKit

用 ARC 编译 `native/PermissionGuide.m`，导入 `native/PermissionGuide.h`，链接 AppKit、CoreGraphics、Foundation 和 QuartzCore。在宿主和组件中定义相同的可选宏（见上表），启用辅助功能时还需链接 ApplicationServices。

在主线程的按钮回调中调用 `MPGOpenSettings(MPGScreenRecording)`。应用再次激活时，检查 `MPGReadStatus(MPGScreenRecording) == MPGGranted`。

### React

宿主提供一个引用稳定的 `PermissionAdapter` 对象。它的 `status()` 和 `openSettings()` 方法返回 Promise，成功时返回 `required`、`guiding`、`granted`、`manual` 或 `unsupported`，失败时拒绝 Promise。传入 `null` 会隐藏入口。

```tsx
import { PermissionRow, usePermissionGuide, type PermissionAdapter } from 'mac-permission-guide-react'

function RecordingAccess({ adapter }: { adapter: PermissionAdapter | null }) {
  const guide = usePermissionGuide(adapter)
  return <PermissionRow guide={guide} />
}
```

默认标题为“屏幕录制权限”。接入辅助功能时，传入相应的适配器并设置 `permission="accessibility"`。该属性只选择标题，实际操作哪项权限由适配器决定。自定义 `label` 优先于内置标题。`locale="ja"` 仅将 React 权限行切换为日语。

窗口重新获得焦点时组件会刷新状态，引导中每 1.5 秒检查一次。可检测的权限请确认 `guide.status === 'granted'`，完全磁盘访问需由宿主验证。检测失败时状态为 `unknown`，可用 `guide.refresh()` 重试。打开设置失败时可通过 `guide.failed` 提示用户。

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

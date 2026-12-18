# mac-permission-guide

在 macOS 桌面应用中提供主动授权入口。用户点击按钮后，组件打开对应的系统设置页，并在旁边显示可拖动的当前应用图标。用户亲自将应用拖入列表并打开开关。系统设置关闭或切到其他应用时浮条隐藏。授权生效、点击关闭或约 3 分钟超时后结束引导。

| 使用场景 | 引入内容 |
|---|---|
| Rust / Tauri | 通过 Cargo 路径依赖引入本目录。原生库不依赖 Tauri |
| AppKit | 直接编译 native/PermissionGuide.m，开启 ARC，导入同目录头文件，链接 AppKit、CoreGraphics、Foundation 和 QuartzCore |
| React | 引入 react/index.tsx 或仅使用 usePermissionGuide。由宿主提供两个异步操作，不直接访问系统 API |

## 安装

[交互演示](https://zhouhua.site/projects/mac-permission-guide) · [Rust 包](https://crates.io/crates/mac-permission-guide) · [React 包](https://www.npmjs.com/package/mac-permission-guide-react)

在 Rust 应用中运行 `cargo add mac-permission-guide@0.1.0`。需要辅助功能时追加 `--features accessibility`。

使用 React 的宿主可在前端工程运行 `npm install mac-permission-guide-react@0.1.0`。宿主仍需提供原生接口。

## 本地试用

也可按源码或本地压缩包接入。Rust 和 React 分别打包，可单独使用。MIT 许可见 LICENSE。完整仓库中的测试与示例命令在仓库根目录执行。

在安装 Xcode 的 Mac 上执行 `cargo run --locked --example status`，仅读取当前进程的屏幕录制状态。要体验拖动，请在有事件循环的 .app 中接入下面的按钮处理逻辑。命令行进程的状态不能代表目标应用。

## Rust 接入

例如把解压后的 permission-guide 放在仓库的 packages/ 下，在平级的 src-tauri/Cargo.toml 添加以下内容。

```toml
[target.'cfg(target_os = "macos")'.dependencies]
mac-permission-guide = { path = "../packages/permission-guide" }
```

在 AppKit 主线程执行。Tauri 宿主可在异步命令中用 window.run_on_main_thread 调度，再把结果传回调用方。

```rust
use mac_permission_guide::{Error, Permission};

fn screen_recording(open: bool) -> Result<&'static str, Error> {
    let screen = Permission::ScreenRecording;
    let status = if open { screen.open_settings()? } else { screen.status()? };
    Ok(status.as_str())
}
```

- 读取状态用 status()，不弹出设置。仅在用户主动点击后调用 open_settings()。调用 dismiss() 可结束当前权限的引导，不撤销系统授权。
- 默认只有屏幕录制。需要辅助功能的宿主可在依赖上加 `features = ["accessibility"]`，再用 Permission::Accessibility。原生直接编译时等效选项为 MPG_ACCESSIBILITY=1 并链接 ApplicationServices。此功能默认不编译。
- 非 macOS 目标直接使用本库时返回 unsupported。在其他线程访问 AppKit 时返回 WrongThread。未打包成 .app 时没有可拖动的文件，屏幕录制可退回系统授权提示。
- 入口只接受内置的权限类型。宿主负责校验调用窗口和业务授权范围，前端不要传入任意系统设置 URL 或应用路径。

## React 接入

在源码目录使用 Node.js 22.12+ 运行 `npm ci && npm pack`，在 React 18+ 工程运行 `npm install /实际路径/mac-permission-guide-react-0.1.0.tgz`。ESM 入口会导入样式，请使用支持 CSS 导入的打包器。在宿主的 IPC 适配层创建稳定的对象，组件通过参数接收它。

```tsx
import { PermissionRow, usePermissionGuide, type PermissionAdapter } from 'mac-permission-guide-react'

function RecordingAccess({ adapter }: { adapter: PermissionAdapter | null }) {
  const guide = usePermissionGuide(adapter)
  return <>
    <PermissionRow guide={guide} label="屏幕录制权限" locale="zh" />
    {guide.failed && <p>无法打开系统设置，请重试。</p>}
    {guide.status === 'guiding' && <p>将悬浮条上的应用图标拖入列表，打开开关。</p>}
  </>
}
```

适配器的 status() 和 openSettings() 返回 Promise，成功时返回 required、guiding、granted 或 unsupported。失败时拒绝 Promise。传入 null 会隐藏入口。组件重新获得焦点时刷新状态，引导中每 1.5 秒检查一次，原生引导关闭后停止轮询。卸载时释放监听与计时器。检测失败显示 unknown，可用 guide.refresh() 重试。

组件支持 zh / en 文案，可传 icon、actionIcon、className。使用 --mpg-surface、--mpg-accent、--mpg-text、--mpg-secondary、--mpg-success 覆盖颜色。原生浮条读取系统语言、当前应用包的显示名称和图标。长名称悬停可查看全文。

## 验证范围

从本目录运行 `cargo test --locked --all-features`。在装有 Xcode 的 Mac 上运行 `sh tests/check-panel.sh`，使用隔离的临时应用包检查宿主识别、拖放文件 URL 和关闭后的清理。运行 `npm ci && npm test` 编译适配层并测试状态机。再用 `sh tests/packages.sh` 打包并在临时目录验证两个包。选择完整 Xcode 可在命令前设置 `DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer`。

测试不切换系统权限。实际设置页接收拖放、系统要求的身份确认和重新启动，需要在目标 macOS 版本上实测。单个进程只保留一个引导浮条。不要把系统设置已打开当作已授权。其他权限可能需要不同的系统交互，不能仅替换标题。

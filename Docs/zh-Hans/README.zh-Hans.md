# RunProcess PTY

> [English](../../README.md) · 简体中文 · [繁體中文](../zh-Hant/README.zh-Hant.md)

> [!WARNING]
> 本仓库（`RunProcessPTY`）是 [RunProcess](https://github.com/CaoHaoran-Dev/RunProcess) 的 **PTY 实验分支**。它不是正式发布版本，没有稳定版 / Preview 通道，行为、数据格式和配置都可能随时变更。

本文档主要说明本分支与原版 RunProcess 的区别。原版的启动器界面、历史记录、工作流、远程 Mac、App Intents、外观风格等功能请参考上游文档。

## 与原版 RunProcess 的区别

| 方面 | 原版 RunProcess | 本 PTY 分支 |
| :--- | :--- | :--- |
| 分发方式 | 正式版 / 预览版、发布 ZIP、Homebrew、更新源 | 仅实验分支，从源码构建；没有 Preview / Beta 通道 |
| 应用标识 | `RunProcess.app` | `RunProcessPTY.app`，显示名 **RunProcess PTY**，Bundle ID `com.HaoranCao.RunProcessPTY` |
| PTY 支持 | 管道方式执行命令 | 可选的 **PTY 模式** 在真正的伪终端中执行本地命令，支持 `nano`、`vim`、`htop` 等交互式/TUI 程序 |
| PTY 开关位置 | — | 位于 **设置 → 会话**，不依赖会话模式 |
| 会话模式 + PTY | 常驻会话 shell 使用管道 | 两者同时开启时，常驻会话 shell 本身运行在 PTY 中 |
| 交互程序识别 | 直接拒绝交互式命令 | 扩充白名单 + 运行时检测终端控制序列；小众 TUI/CLI 程序会自动切换到终端视图 |
| 强制 PTY | — | 在命令输入框按 `⌘I` 可强制当前命令以 PTY 模式执行；终端激活时 `⌘I` 在 PTY 输入和 RunProcess 输入之间切换 |
| 终端输入 | — | 完整转发键盘输入，支持 Ctrl / Option / 方向键 / 功能键、粘贴、Bracketed Paste、resize / SIGWINCH，以及 macOS 输入法组合输入（中文、日文、韩文等） |
| 终端输出 | 输出区解析 ANSI 颜色 | 类 VT100/xterm 终端屏幕：备用屏幕、光标定位、清屏/擦除/滚动区域、宽字符、组合字符、跨 chunk UTF-8、256 色/真彩色、DEC 图形字符集 |
| 终端外观 | — | 透明底 + 随浅色/深色外观变化的系统动态颜色；macOS 26+ 上 Lite UI 及其终端输入栏适配 Liquid Glass |
| 别名显示 | 执行别名时输入框和历史替换为展开内容 | 每个别名可开启 **执行时显示不展开**（`keepAliasOnExecute: true`）：仍执行展开后的命令，但输入框和历史保留别名 |
| PTY 交互开关 | — | 已移除，不再保留单独的 PTY-to-PTY 占位开关 |
| 远程兼容性 | 远程协议 v2 | 远程服务端与协议未改动，原版远程客户端仍可连接 |
| 数据/配置隔离 | `RunProcess` 标识与 `_runprocess._tcp` | 数据目录 `RunProcess-PTY`、设置前缀 `pty.`、Keychain 服务 `com.runprocess.pty.remote`、Bonjour `_runprocess-pty._tcp`、编译条件 `PTY`、`RunProcessBranch = PTY`；可与原版并存 |
| 更新源 | 上游 `RunProcess` 发布页 | 更新源指向 `RunProcessPTY` 仓库 |
| 清理的原仓库文件 | 上游包含 | 已移除 Preview target/scheme/testplan/beta plist、每夜构建工作流、发行说明、预览版分发页面、贡献/安全文档以及本地 Xcode 用户数据 |

## 新增快捷键

| 操作 | 按键 |
| :--- | :--- |
| 强制当前命令以 PTY 模式执行（不在终端中时） | `⌘I` |
| 在 PTY 输入和 RunProcess 输入之间切换焦点（终端激活时） | `⌘I` |

## 从源码构建

```bash
git clone https://github.com/CaoHaoran-Dev/RunProcessPTY.git
cd RunProcessPTY
xcodebuild -project RunProcess.xcodeproj \
  -scheme RunProcess \
  -configuration Release \
  -destination "platform=macOS" \
  -derivedDataPath build \
  CODE_SIGNING_ALLOWED=NO \
  build
```

产物在 `build/Build/Products/Release/RunProcessPTY.app`。需要 Xcode 16.0 或更高版本。

## 数据文件

用户数据存放在 `~/Library/Application Support/RunProcess-PTY/`（内部文件布局与原版一致，数据与原版隔离）：

```
├── aliases.yml
├── history.yml
├── paths.yml
├── workflows.yml
├── remote_hosts.yml
├── paired_clients.yml
├── remote_access.yml
└── remote_audit.jsonl
```

远程协议文档：[Remote Protocol v2](Remote-Protocol.zh-Hans.md)。

本项目基于 [MIT License](LICENSE.zh-Hans.md) 开源。

<div align="center">
  <sub>MIT © 2026 <a href="https://github.com/CaoHaoran-Dev">CaoHaoran-Dev</a></sub>
</div>

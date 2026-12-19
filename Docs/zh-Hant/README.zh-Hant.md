# RunProcess PTY

> [English](../../README.md) · [简体中文](../zh-Hans/README.zh-Hans.md) · 繁體中文

> [!WARNING]
> 本儲存庫（`RunProcessPTY`）是 [RunProcess](https://github.com/CaoHaoran-Dev/RunProcess) 的 **PTY 實驗分支**。它不是正式發行版本，沒有穩定版 / Preview 通道，行為、資料格式和設定都可能隨時變更。

本文檔主要說明本分支與原版 RunProcess 的差異。原版的啟動器介面、歷史記錄、工作流、遠端 Mac、App Intents、外觀風格等功能請參考上游文件。

## 與原版 RunProcess 的差異

| 方面 | 原版 RunProcess | 本 PTY 分支 |
| :--- | :--- | :--- |
| 分發方式 | 正式版 / 預覽版、發佈 ZIP、Homebrew、更新來源 | 僅實驗分支，從原始碼建置；沒有 Preview / Beta 通道 |
| 應用程式標識 | `RunProcess.app` | `RunProcessPTY.app`，顯示名稱 **RunProcess PTY**，Bundle ID `com.HaoranCao.RunProcessPTY` |
| PTY 支援 | 以管道方式執行指令 | 可選的 **PTY 模式** 在真正的偽終端中執行本機指令，支援 `nano`、`vim`、`htop` 等互動式/TUI 程式 |
| PTY 開關位置 | — | 位於 **設定 → 工作階段**，不依賴工作階段模式 |
| 工作階段模式 + PTY | 常駐工作階段 shell 使用管道 | 兩者同時開啟時，常駐工作階段 shell 本身在 PTY 中執行 |
| 互動程式辨識 | 直接拒絕互動式指令 | 擴充白名單 + 執行時偵測終端控制序列；小眾 TUI/CLI 程式會自動切換到終端檢視 |
| 強制 PTY | — | 在指令輸入框按 `⌘I` 可強制目前指令以 PTY 模式執行；終端啟用時 `⌘I` 在 PTY 輸入和 RunProcess 輸入之間切換 |
| 終端輸入 | — | 完整轉發鍵盤輸入，支援 Ctrl / Option / 方向鍵 / 功能鍵、貼上、Bracketed Paste、resize / SIGWINCH，以及 macOS 輸入法組合輸入（中文、日文、韓文等） |
| 終端輸出 | 輸出區解析 ANSI 色彩 | 類 VT100/xterm 終端畫面：備用畫面、游標定位、清除/擦除/捲動區域、寬字元、組合字元、跨 chunk UTF-8、256 色/真彩色、DEC 圖形字元集 |
| 終端外觀 | — | 透明底 + 隨淺色/深色外觀變化的系統動態顏色；macOS 26+ 上 Lite UI 及其終端輸入列適配 Liquid Glass |
| 別名顯示 | 執行別名時輸入框和歷史替換為展開內容 | 每個別名可開啟 **執行時顯示不展開**（`keepAliasOnExecute: true`）：仍執行展開後的指令，但輸入框和歷史保留別名 |
| PTY 互動開關 | — | 已移除，不再保留獨立的 PTY-to-PTY 佔位開關 |
| 遠端相容性 | 遠端協定 v2 | 遠端服務端與協定未改動，原版遠端用戶端仍可連線 |
| 資料/設定隔離 | `RunProcess` 標識與 `_runprocess._tcp` | 資料目錄 `RunProcess-PTY`、設定前綴 `pty.`、Keychain 服務 `com.runprocess.pty.remote`、Bonjour `_runprocess-pty._tcp`、編譯條件 `PTY`、`RunProcessBranch = PTY`；可與原版並存 |
| 更新來源 | 上游 `RunProcess` 發佈頁 | 更新來源指向 `RunProcessPTY` 儲存庫 |
| 清理的原儲存庫檔案 | 上游包含 | 已移除 Preview target/scheme/testplan/beta plist、每夜建置工作流、發行說明、預覽版分發頁面、貢獻/安全性文件以及本機 Xcode 使用者資料 |

## 新增快速鍵

| 動作 | 按鍵 |
| :--- | :--- |
| 強制目前指令以 PTY 模式執行（不在終端中時） | `⌘I` |
| 在 PTY 輸入和 RunProcess 輸入之間切換焦點（終端啟用時） | `⌘I` |

## 從原始碼建置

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

產物在 `build/Build/Products/Release/RunProcessPTY.app`。需要 Xcode 16.0 或以上版本。

## 資料檔案

使用者資料儲存在 `~/Library/Application Support/RunProcess-PTY/`（內部檔案佈局與原版一致，資料與原版隔離）：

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

遠端協定文件：[Remote Protocol v2](Remote-Protocol.zh-Hant.md)。

本專案基於 [MIT License](../../LICENSE.md) 開源。

<div align="center">
  <sub>MIT © 2026 <a href="https://github.com/CaoHaoran-Dev">CaoHaoran-Dev</a></sub>
</div>

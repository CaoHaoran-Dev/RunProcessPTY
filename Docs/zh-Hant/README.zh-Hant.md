<div align="center">

<img src="../../Images/AppIcon.png" width="112" alt="RunProcess 應用程式圖示">

<h1>RunProcess PTY</h1>

<p><strong>macOS 上的 Spotlight 風格指令啟動器。</strong><br>
一個快速鍵，真實 shell，輸出清晰可讀。</p>

<p>
  <a href="#系統需求"><img src="https://img.shields.io/badge/macOS-13.0%2B-1c1c1e?style=flat-square&logo=apple&logoColor=white" alt="macOS 13+"></a>
  <a href="#技術棧"><img src="https://img.shields.io/badge/SwiftUI-native-F05138?style=flat-square&logo=swift&logoColor=white" alt="SwiftUI"></a>
  <a href="../../LICENSE.md"><img src="https://img.shields.io/badge/license-MIT-2EA44F?style=flat-square" alt="MIT License"></a>
</p>

<p>
  <a href="#安裝"><strong>下載</strong></a> ·
  <a href="#功能">功能</a> ·
  <a href="#快速鍵">快速鍵</a> ·
  <a href="#遠端-mac">遠端 Mac</a> ·
  <a href="#從原始碼建置">從原始碼建置</a>
</p>

<p><a href="../../README.md">English</a> · <a href="../zh-Hans/README.zh-Hans.md">简体中文</a> · 繁體中文</p>

</div>

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="../../Images/RunProcessDemo-Dark.png">
    <img src="../../Images/RunProcessDemo-Light.png" alt="RunProcess 執行 fastfetch" width="100%">
  </picture>
</p>

RunProcess 是一款輕量的 macOS 指令啟動器，靈感來自 Windows 的「執行」對話框，但背後是真正的 shell。用一個快速鍵叫出它，輸入指令，直接看結果——支援 ANSI 色彩、Tab 補全、歷史、別名、sudo 和遠端 Mac。

> [!NOTE]
> [!WARNING]
> **實驗分支** — 本儲存庫（`RunProcessPTY`）是 RunProcess 的 PTY 實驗分支，不是正式發行版本。它沒有穩定版或 Preview / Beta 通道，行為、資料格式和設定都可能隨時變更。請從原始碼建置並自行承擔使用風險。
>
> 本分支只建置一個名為 **RunProcess PTY**（`RunProcessPTY.app`）的應用程式。設定中帶有 `PTY` 分支標識（`PTY` 編譯條件、`RunProcessBranch = PTY`、`RunProcessPTY` bundle identifier、`RunProcess-PTY` 資料目錄、`pty.` 設定前綴，以及 `_runprocess-pty._tcp` Bonjour 服務），因此可以與上游 RunProcess 並存。

## 安裝

實驗分支目前需要[從原始碼建置](#從原始碼建置)。

### 系統需求

- macOS 13.0 或以上版本
- Apple Silicon 或 Intel

## 功能

| 能力 | 你能得到 |
| :--- | :--- |
| **直接執行** | 任意 shell 指令，即時輸出；完整 ANSI（8/16/256 色與 24 位元真彩色）、Tab 補全、多行輸入、拖放檔案路徑、YAML 工作流。 |
| **快速找回** | 依 frecency 排序的歷史（`↑` / `↓`）、`⌘H` 模糊搜尋、別名、指令建議、自訂執行檔路徑。 |
| **原生體驗** | 經典或極簡視窗、無 / 毛玻璃 / 液態玻璃、緊湊的 Spotlight 風格面板、多視窗（各自獨立工作階段）、失焦自動隱藏、內建輔助說明。 |
| **保持掌控** | sudo 密碼只存在記憶體；可選「永遠以 root 身分執行」、常駐工作階段 shell、自訂 shell 與工作目錄、可讀的錯誤解釋。 |
| **遠端 Mac** | 配對另一台 Mac，每台主機一條加密串流連線；被控端掌握 shell/PATH/逾時，並依能力逐項授權、支援禁用詞和稽核日誌。 |
| **照你的習慣來** | App Intents 串接快捷指令和 Siri；自訂 `❯_` 選單列圖示；八種介面語言。 |

## 使用

點擊選單列的 `❯_` 圖示（或按 `⌘⌥R`），輸入指令，按下 `Enter`。

| 試試這個 | 會發生什麼 |
| :--- | :--- |
| `ls ~/Downloads` | 列出檔案 |
| `open .` | 在 Finder 中開啟目前目錄 |
| `git status` | 顯示 Git 狀態（帶色彩） |
| `/System/Applications/Calculator.app` | 啟動計算機，`open` 前綴會自動加上 |

> [!TIP]
> 從 Finder 拖入檔案會自動插入轉義後的路徑。`Tab` 開啟補全彈出視窗，`↑` / `↓` 瀏覽歷史，`⇧Enter` 換行。

## 快速鍵

| 動作 | 按鍵 | 動作 | 按鍵 |
| :--- | :--- | :--- | :--- |
| 顯示 / 隱藏視窗 | `⌘⌥R` | 執行 | `Enter` |
| 新增視窗 | `⌘N` | 換行 | `⇧Enter` |
| 隱藏視窗 | `⌘W` | 補全 | `Tab` |
| 開啟設定 | `⌘,` | 歷史 | `↑` / `↓` |
| 開啟輔助說明 | `⌘/` | 歷史搜尋 | `⌘H` |
| 檢查更新 | `⌘U` | 重新執行上一條 | `⌘R` |
| 結束 | `⌘Q` | | |

`⌘⌥R` 可在 **設定 → 一般** 中自訂。

## 介面

### 介面模式

在 **設定 → 外觀 → 介面模式** 中：

| 模式 | 外觀 | 適合 |
| :--- | :--- | :--- |
| **經典** | 標準視窗，包含輸入框、sudo 開關和輸出區 | 長輸出和仔細檢視 |
| **極簡** | 類似 Spotlight 的單行輸入，只有輸出時才展開 | 快速執行單一指令 |

修改後只對新開啟的視窗生效。

### 外觀模式

在 **設定 → 外觀** 中選擇：

| 模式 | 說明 | 支援系統 |
| :--- | :--- | :--- |
| 無 | 純色系統視窗背景 | macOS 13.0 及以上 |
| 毛玻璃 | `NSVisualEffectView` 模糊 | macOS 13.0 及以上 |
| 液態玻璃 | 原生 Liquid Glass 材質 | macOS 26 及以上 |

macOS 15 及更早版本預設毛玻璃，macOS 26 及以上版本預設液態玻璃。不支援的系統會隱藏液態玻璃選項。外觀只套用到主視窗和「關於」視窗；設定與輔助說明沿用系統外觀。

### 視窗行為

RunProcess 是選單列應用程式：隱藏 Dock 圖示，主視窗是緊湊的 Spotlight 風格面板，會隨輸出內容展開。預設失焦後自動隱藏所有視窗，與 Spotlight 一致，可在 **設定 → 一般** 中關閉。

### 輔助說明

按下 `⌘/` 或從選單列選擇 **RunProcess 輔助說明**。輔助說明視窗有側邊欄，涵蓋總覽、鍵盤快速鍵、指令技巧、工作階段模式、以 root 身分執行、別名、外觀和遠端執行。

## Shell 與執行

### Shell

在 **設定 → 一般 → Shell** 中選擇執行指令所用的 Shell。RunProcess 支援自訂 Shell，例如 `bash`、`fish`，但 **工作階段模式** 和 **自訂 PATH 注入** 需要 `zsh`。

### PTY 模式

**PTY 模式** 位於 **設定 → 工作階段**，不再依賴工作階段模式。開啟後本機指令會在偽終端（PTY）中執行，`nano`、`vim` 等互動式程式可以正常接收鍵盤輸入並繪製介面；如果同時開啟工作階段模式，新開啟的工作階段視窗會使用常駐 PTY shell。

**設定 → 工作階段** 中的實驗性開關 **PTY 與 PTY 互動** 目前只儲存設定，用於後續的遠端 PTY 互動；它不會改變現有遠端連線，因此舊版遠端用戶端仍可正常連線。

### 工作階段模式

在 **設定 → 工作階段** 中啟用。只影響新開啟的視窗。

工作階段模式下，每個視窗持有一個長駐 `zsh` 行程，`cd`、`export` 等指令會在同一視窗的後續指令中生效，行為更接近真實終端機。

視窗標題會顯示為 `RunProcess - 工作階段 — <目前目錄>`。

| 行為 | 非工作階段 | 工作階段 |
| :--- | :--- | :--- |
| 執行 `cd` 後 | 仍停留在預設工作目錄 | 切換至新目錄 |
| 執行 `export` 後 | 環境變數遺失 | 保留環境變數 |
| 啟動額外開銷 | 每個指令開啟新 shell | 重複使用單一 shell |
| 隔離性 | 完全隔離 | 工作階段內共享狀態 |

### Sudo

勾選「以 root 身分執行」後執行指令，會跳出密碼提示。

每次執行 sudo 指令都需要重新輸入密碼。密碼僅在執行期間存於記憶體，不會被儲存或記錄。

在 **設定 → Sudo** 中開啟 **永遠以 root 身分執行**，主視窗的 sudo 開關會鎖定為開且不可改，圖示變成實心鎖。每次執行仍會跳出密碼提示。

### 路徑

**設定 → 路徑** 面板有兩個部分。

**預設工作目錄** 設定新視窗的工作目錄。未設定時使用使用者主目錄；如果設定的路徑不存在，會自動退回主目錄，並在設定面板中顯示警告。

**自訂路徑** 新增資料夾，裡面的命令列工具和 `.app` 可以直接用名稱執行。

| 輸入 | 執行 |
| :--- | :--- |
| `myscript`（位於此處新增的 `~/bin` 中） | `~/bin/myscript` |
| `fastfetch`（透過 Homebrew 安裝） | `/opt/homebrew/bin/fastfetch` |
| `Safari`（於此處新增 `/Applications`） | `/Applications/Safari.app` |

這裡的資料夾會被 **附加到 PATH**，所以系統 PATH 和你在設定檔裡設定的 PATH 都會保留。命令列工具由 Shell 自己按 PATH 解析。`.app` 會以不區分大小寫的方式比對，並透過 `open` 啟動。

自訂路徑存放在 `~/Library/Application Support/RunProcess-PTY/paths.yml`：

```yml
paths:
  - /Applications
  - ~/bin
  - /opt/homebrew/bin
```

變更立即生效。自訂 PATH 注入需要 `zsh`。

### 別名

別名讓你為常用指令定義短名稱。在補全彈出視窗裡，別名排在歷史和指令建議前面，工作流則排在最前。

| 別名 | 展開為 |
| :--- | :--- |
| `gs` | `git status` |
| `gp` | `git pull --rebase` |
| `ll` | `ls -lah` |
| `serve` | `python3 -m http.server 8000` |

自訂別名存放在 `~/Library/Application Support/RunProcess-PTY/aliases.yml`：

```yml
aliases:
  - name: gs
    expansion: git status
  - name: serve
    expansion: python3 -m http.server 8000
```

手動編輯檔案後請重新啟動應用程式；在 **設定 → 別名** 裡做的變更會立即生效。

### 指令歷史

你在視窗裡執行的每條指令都會被記錄。歷史支援兩個功能：

- **`↑` / `↓` 瀏覽** —— 依 frecency 排序：經常使用、最近用過的排前面
- **`⌘H` 搜尋** —— 全量模糊比對（`gst` 能符合 `git status`）

歷史存放在 `~/Library/Application Support/RunProcess-PTY/history.yml`。最多 500 筆，超出時先淘汰最久未用的。可以在選單列點 **清除指令歷史** 清空全部。

### 工作流

在 **設定 → 工作流** 中儲存多行腳本，然後在輸入框裡輸入工作流名稱即可執行。它們存放在 `~/Library/Application Support/RunProcess-PTY/workflows.yml`：

```yml
workflows:
  - name: deploy
    description: Deploy to production
    commands: |
      git pull
      npm run build
```

## 遠端 Mac

RunProcess 可以操作另一台開啟了 **設定 → 遠端 → 允許遠端控制** 的 Mac。

| 角色 | 負責 |
| :--- | :--- |
| **被控端** | 掌握能力（指令、工作流、root、別名、歷史、檔案）、禁用詞、最大逾時、已配對用戶端和稽核日誌。指令使用被控端自己的 shell、工作目錄和 PATH；root 指令仍需要被控端的「以 root 身分執行」權限。 |
| **控制端** | 在 **設定 → 遠端 → 新增主機** 裡配對一次，然後在選單列的「遠端」子選單裡選擇主機。配對過程加密，並使用挑戰回應認證；token 存在 Keychain。 |
| **連線** | 每台主機一條常駐加密連線，帶心跳、串流輸出、取消和逾時；取消或逾時會終止整個遠端行程群組。 |

配對分三步：

1. 在被控端開啟 **允許遠端控制**，並授予需要的能力。
2. 在控制端開啟 **設定 → 遠端 → 新增主機**，填入位址、連接埠和 6 位配對碼。
3. 在選單列的「遠端」子選單裡選擇主機。

> [!IMPORTANT]
> 3.6.3 使用 v2 協定。兩台 Mac 都更新後重新配對；v1 配對會被拒絕，不會降級。

協定細節見 [遠端協定 v2](Remote-Protocol.zh-Hant.md)。

## 快捷指令 (App Intents)

RunProcess 接入了 macOS 快捷指令和 Siri，你可以使用以下動作：

- **執行指令** —— 在背景下執行指令並傳回輸出
- **搜尋指令歷史** —— 尋找以前執行過的指令
- **新增別名** —— 透過快捷指令自動建立別名
- **清除指令歷史** —— 清空所有紀錄
- **執行遠端指令** —— 在已配對的 Mac 上執行指令
- **搜尋遠端歷史** —— 搜尋已配對 Mac 的指令歷史

## 更新

RunProcess 使用 [Sparkle](https://sparkle-project.org) 提供更新。

- **檢查更新** —— 選單列，或按 `⌘U`
- **自動檢查** —— 每天一次，在 **設定 → 更新** 中切換
- **自動下載** —— 在 **設定 → 更新** 中切換；安裝仍需確認

更新套件經過密碼學簽章，安裝前會驗證。

## 資料檔案

RunProcess PTY 將使用者資料儲存於 `~/Library/Application Support/RunProcess-PTY/`：

```
├── aliases.yml         # 指令別名
├── history.yml         # 指令歷史（最多 500 筆）
├── paths.yml           # 自訂執行檔搜尋路徑
├── workflows.yml       # 多行工作流
├── remote_hosts.yml    # 本機可以控制的遠端主機
├── paired_clients.yml  # 允許控制本機的裝置
├── remote_access.yml   # 遠端權限和禁用詞
└── remote_audit.jsonl  # 遠端執行稽核日誌
```

較舊的 JSON 檔案（`aliases.json`、`history.json`）首次啟動會自動移轉。

## 語言

RunProcess 支援英文、簡體中文、繁體中文、日文、韓文、法文、德文和西班牙文。若要僅針對 RunProcess 使用不同語言，請前往 **系統設定 → 一般 → 語言與地區 → 應用程式** 並選擇 RunProcess。此功能需要 macOS 13 或以上版本。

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

## 技術棧

| 層 | 使用 |
| :--- | :--- |
| 語言與介面 | Swift、SwiftUI |
| 更新 | [Sparkle](https://sparkle-project.org) |
| 全域快速鍵 | [KeyboardShortcuts](https://github.com/sindresorhus/KeyboardShortcuts) |
| 遠端連線 | RemoteLinkKit（Swift Package） |
| 設定 | YAML（[Yams](https://github.com/jpsim/Yams)） |

## 實驗分支

本分支用於在 RunProcess 上進行 PTY 相關實驗開發，尚不適合日常使用，也不提供穩定性保證；介面、儲存格式和遠端協定都可能隨時變更。CI 在 `main`、`master`、`dev` 和 `pty` 分支執行。已移除只適用於上游儲存庫的檔案：每夜建置工作流、發行說明、預覽版分發頁面，以及貢獻/安全性文件。

本專案基於 [MIT License](../../LICENSE.md) 開源。

<div align="center">
  <sub>MIT © 2026 <a href="https://github.com/CaoHaoran-Dev">CaoHaoran-Dev</a></sub>
</div>

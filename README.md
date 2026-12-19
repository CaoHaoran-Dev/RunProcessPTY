# RunProcess PTY

> English · [简体中文](Docs/zh-Hans/README.zh-Hans.md) · [繁體中文](Docs/zh-Hant/README.zh-Hant.md)

> [!WARNING]
> This repository (`RunProcessPTY`) is an **experimental PTY branch** of [RunProcess](https://github.com/CaoHaoran-Dev/RunProcess). It is not an official release, has no Stable/Preview channels, and its behavior, data format, and configuration may change without notice.

This README only documents differences from the upstream RunProcess project. For the original feature set (launcher UI, history, workflows, remote Macs, App Intents, visual styles, and so on), refer to the upstream documentation.

## Differences from upstream RunProcess

| Area | Upstream RunProcess | This PTY branch |
| :--- | :--- | :--- |
| Distribution | Stable and Preview channels, release ZIPs, Homebrew, update feeds | Experimental branch only; build from source; no Preview/Beta channel |
| App identity | `RunProcess.app` | `RunProcessPTY.app`, display name **RunProcess PTY**, bundle ID `com.HaoranCao.RunProcessPTY` |
| PTY support | Pipe-based command execution | Optional **PTY Mode** runs local commands in a real pseudo-terminal; interactive programs such as `nano`, `vim`, `htop`, and other TUIs work |
| PTY setting | — | Located under **Settings → Session**; independent of Session Mode |
| Session Mode + PTY | Persistent shell uses pipes | When both are enabled, the persistent session shell itself runs inside a PTY |
| Interactive detection | Interactive commands are rejected | Expanded whitelist plus runtime detection of terminal control sequences; niche TUI/CLI tools switch to the terminal automatically |
| Force PTY | — | Press `⌘I` in the command input to force the current command into PTY mode; inside an active terminal `⌘I` toggles focus between PTY input and RunProcess input |
| Terminal input | — | Full keyboard input forwarding, Ctrl/Option/navigation/function keys, paste, bracketed paste, resize/SIGWINCH, and macOS IME composition for multilingual text |
| Terminal output | ANSI color parsing in the output view | VT100/xterm-style terminal screen with alternate screen, cursor movement, erase/scroll regions, wide characters, combining marks, UTF-8 split chunks, 256/truecolor, and DEC special graphics |
| Terminal appearance | — | Transparent background with dynamic light/dark system colors; Lite UI and its terminal input bar follow Liquid Glass on macOS 26+ |
| Alias display | Executing an alias replaces the input and history with its expansion | Per-alias option **Keep alias unexpanded when executing** (`keepAliasOnExecute: true`); the expansion still runs, but the input field and history keep the alias name |
| PTY interaction switch | — | Removed; there is no separate PTY-to-PTY placeholder switch |
| Remote compatibility | Remote protocol v2 | Remote server/protocol is unchanged, so original remote clients can still connect |
| Data/config isolation | `RunProcess` identifiers and `_runprocess._tcp` | Data directory `RunProcess-PTY`, defaults prefix `pty.`, Keychain service `com.runprocess.pty.remote`, Bonjour `_runprocess-pty._tcp`, compile condition `PTY`, `RunProcessBranch = PTY`; coexists with upstream RunProcess |
| Update feed | Upstream `RunProcess` releases | Update feeds point to the `RunProcessPTY` repository |
| Removed upstream-only files | Included in upstream | Preview target/scheme/testplan/beta plist, nightly workflow, release notes, preview distribution page, contributing/security docs, and stale Xcode user data were removed |

## New keyboard shortcut

| Action | Key |
| :--- | :--- |
| Force current command to execute in PTY mode (outside terminal) | `⌘I` |
| Toggle focus between PTY input and RunProcess input (inside terminal) | `⌘I` |

## Build from source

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

The built app is at `build/Build/Products/Release/RunProcessPTY.app`. Requires Xcode 16.0 or later.

## Data files

User data is stored in `~/Library/Application Support/RunProcess-PTY/` (same file layout as upstream, isolated from upstream data):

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

Remote protocol reference: [Remote Protocol v2](Docs/en/Remote-Protocol.md).

RunProcess is released under the [MIT License](LICENSE.md).

<div align="center">
  <sub>MIT © 2026 <a href="https://github.com/CaoHaoran-Dev">CaoHaoran-Dev</a></sub>
</div>

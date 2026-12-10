# Antigravity Statusline

[![Release](https://img.shields.io/github/v/release/chawannua/antigravity-statusline?color=3282b8&label=version&style=flat-square)](https://github.com/chawannua/antigravity-statusline/releases)
![License](https://img.shields.io/github/license/chawannua/antigravity-statusline?style=flat-square)
![Platform](https://img.shields.io/badge/platform-Windows%20%7C%20Linux%20%7C%20macOS-blue?style=flat-square)
![Stars](https://img.shields.io/github/stars/chawannua/antigravity-statusline?style=flat-square)

Two-line statusline for Antigravity CLI, matching [claude-statusline](https://github.com/chawannua/claude-statusline), with live context gauges, token reset countdowns, and quota telemetry.

## Preview

![Antigravity Statusline Preview](assets/preview.png)

## Features

- **Vivid High-Contrast Palette**: Same look as claude-statusline, tagged `agy`.
- **Context Telemetry**: Real-time context window usage gauge with input tokens and window size.
- **Quota & Reset Countdowns**: Live 5-hour and 7-day rate-limit tracking with exact target reset time and relative countdown.
- **Git Integration**: Current working directory, branch, dirty status, commits ahead/behind, and local fallback.
- **Ultra Fast**: Lightweight, non-blocking execution with minimal dependencies (`git`; the bash script also needs `jq`).

## Quick Install

### macOS / Linux

Requires `jq` and `git`.

```bash
mkdir -p ~/.gemini/antigravity-cli/statusline
curl -fsSL https://raw.githubusercontent.com/chawannua/antigravity-statusline/main/statusline.sh -o ~/.gemini/antigravity-cli/statusline/statusline.sh
chmod +x ~/.gemini/antigravity-cli/statusline/statusline.sh
```

Then add this to `~/.gemini/antigravity-cli/settings.json`:

```json
{
  "statusLine": {
    "type": "command",
    "command": "~/.gemini/antigravity-cli/statusline/statusline.sh",
    "enabled": true
  }
}
```

### Windows

```powershell
Invoke-WebRequest -Uri "https://raw.githubusercontent.com/chawannua/antigravity-statusline/main/statusline.ps1" -OutFile "$HOME\statusline.ps1"
. $HOME\statusline.ps1
```

## Configuration (Windows)

Configure the statusline hook in your Antigravity CLI settings:

```json
{
  "statusLine": {
    "type": "command",
    "command": "powershell -ExecutionPolicy Bypass -File C:\\Users\\Chawan.CHAWANNUA\\Desktop\\statusline-agy.ps1"
  }
}
```

## Versioning

This project strictly follows [Semantic Versioning](https://semver.org/) (`Major.Minor.Patch`):

- **Major** (`X.0.0`): Breaking changes (e.g. `BREAKING CHANGE` or `feat!:`, `refactor!:`)
- **Minor** (`0.X.0`): New features (e.g. `feat:`, `feat(...):`)
- **Patch** (`0.0.X`): Bug fixes, refactors, docs, style, etc. (e.g. `fix:`, `refactor:`, `perf:`, `docs:`, `chore:`)

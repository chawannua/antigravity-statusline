# Antigravity Statusline

[![Release](https://img.shields.io/github/v/release/chawannua/antigravity-statusline?color=3282b8&label=version&style=flat-square)](https://github.com/chawannua/antigravity-statusline/releases)
![License](https://img.shields.io/github/license/chawannua/antigravity-statusline?style=flat-square)
![Platform](https://img.shields.io/badge/platform-Windows%20%7C%20macOS%20%7C%20Linux-blue?style=flat-square)
![Stars](https://img.shields.io/github/stars/chawannua/antigravity-statusline?style=flat-square)

A high-contrast, two-line statusline for the Antigravity CLI (`agy`): context gauge,
quota countdowns, git state, and session burn rate — in one glance. Same layout and
palette as [claude-statusline](https://github.com/chawannua/claude-statusline), tagged `agy`.

Two implementations, same layout, same palette, same thresholds. A couple of glyphs
differ; see [Known differences](#known-differences-between-the-two-versions).

| File | Platform | Needs |
|---|---|---|
| `statusline.ps1` | Windows | PowerShell 5.1+ (ships with Windows) |
| `statusline.sh` | macOS / Linux | `bash` and [`jq`](https://jqlang.github.io/jq/) |

## Preview

**Windows — `statusline.ps1`**

![Antigravity Statusline on Windows](assets/preview.png)

**macOS — `statusline.sh`**

![Antigravity Statusline on macOS](assets/preview-macos.png)

Both were rendered from a sample payload, so the numbers are made up and the two
captures do not share one.

## What each segment means

**Line 1 — what you are doing**

| Segment | Example | Notes |
|---|---|---|
| Model | `◆ Gemini 3.8 Flash (High)` | Display name, then parameter summary and reasoning effort |
| Directory | `~\my-project` | `~`-relative inside your home folder, otherwise just the folder name; `workspace` if the payload has no path |
| Git | `⎇ main* ↑2 (f1b3489)` | Branch, `*` if dirty, `↑`/`↓` vs upstream, short commit. `(local)` outside a repo |
| Cost | `$0.92` | Session cost so far |
| Session | `⏱ 14m · $3.94/h` | Elapsed time; the rate appears once the session is 5 minutes old and has a cost |
| Diff | `+128/-37` | Lines added and removed this session |

A session name, when the CLI supplies one, appears as `[name]` after the git segment.

**Line 2 — what you are spending**

| Segment | Example | Notes |
|---|---|---|
| Context | `ctx: ━━━ 19.6% (In: 206k / 1M)` | Share of the context window used, input tokens, window size (1M if the payload omits it) |
| 5-hour quota | `5h: ━━━ 74.9% (10:13 · in 3h 10m)` | Percentage used, local reset time, countdown |
| 7-day quota | `⚠ 7d: ━━━ 87.4% (Tue 00:42 · in 3d 17h)` | Same, with the weekday. `⚠` appears from 85% |
| Version | `agy v1.2.0` | The CLI version from the payload; just `agy` when it supplies none |

Percentages turn yellow at 65% and red at 85%, on every gauge.

A segment is skipped entirely when the payload has nothing for it, so a fresh session
shows a shorter line rather than zeros.

## Install

### Windows (PowerShell)

```powershell
New-Item -ItemType Directory -Force "$HOME\.agy" | Out-Null
Invoke-WebRequest -Uri "https://raw.githubusercontent.com/chawannua/antigravity-statusline/main/statusline.ps1" `
  -OutFile "$HOME\.agy\statusline.ps1"
```

### macOS / Linux (bash)

Needs `jq` and `git` on your `PATH`.

```bash
mkdir -p ~/.gemini/antigravity-cli/statusline
curl -fsSL https://raw.githubusercontent.com/chawannua/antigravity-statusline/main/statusline.sh \
  -o ~/.gemini/antigravity-cli/statusline/statusline.sh
chmod +x ~/.gemini/antigravity-cli/statusline/statusline.sh
```

## Configuration

Point the CLI's `statusLine` hook at the script you installed, in
`~/.gemini/antigravity-cli/settings.json`.

**Windows**

```json
{
  "statusLine": {
    "type": "command",
    "command": "powershell.exe -NoProfile -ExecutionPolicy Bypass -File \"C:\\Users\\demo\\.agy\\statusline.ps1\"",
    "enabled": true
  }
}
```

Use your own path in place of `C:\Users\demo`. `-NoProfile` keeps your PowerShell
profile from slowing the line down or writing into its output, and the quotes keep a
user name with a space in it from breaking the command.

**macOS / Linux**

```json
{
  "statusLine": {
    "type": "command",
    "command": "~/.gemini/antigravity-cli/statusline/statusline.sh",
    "enabled": true
  }
}
```

## Options

| Variable | Default | What it does |
|---|---|---|
| `AGY_STATUSLINE_GIT_TTL` | `3` | Seconds to cache `git` results per directory. `0` disables the cache and asks git every time |

Git is the slowest thing the statusline does, so the result is cached briefly per
directory:

- Windows: `%LOCALAPPDATA%\antigravity-statusline`
- macOS / Linux: `${XDG_CACHE_HOME:-~/.cache}/antigravity-statusline`

Both scripts refuse a cache directory that is not a plain directory they own, and fall
back to calling git directly.

## Try it without the CLI

`mock.json` is a sample payload. Pipe it in to see the line the CLI would get:

```powershell
Get-Content mock.json | powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\statusline.ps1
```

```bash
./statusline.sh < mock.json
```

The git segment reads the `cwd` in the payload, not the folder you run the command
from, so edit `cwd` to a real repository to see the branch filled in.

## Known differences between the two versions

The layout, palette and thresholds match. Two glyphs do not:

| | `statusline.ps1` | `statusline.sh` |
|---|---|---|
| Model bullet | `◆` (U+25C6) | `▸` (U+25B8) |
| Segment separator | `·` (U+00B7) | `│` (U+2502) |

Both are single constants near the top of each script (`$GLYPH_AGY` / `$GLYPH_SEP` and
`G_AGY` / `G_SEP`) if you prefer one set on both machines.

Unlike claude-statusline, neither script looks the version up on disk: no version in
the payload means the badge reads just `agy`.

## Versioning

This project follows [Semantic Versioning](https://semver.org/) (`Major.Minor.Patch`):

- **Major** (`X.0.0`): breaking changes (`BREAKING CHANGE`, `feat!:`, `refactor!:`)
- **Minor** (`0.X.0`): new features (`feat:`)
- **Patch** (`0.0.X`): fixes, refactors, docs, style (`fix:`, `refactor:`, `perf:`, `docs:`, `chore:`)

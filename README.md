<p align="center">
  <img src="assets/icon-1024.png" width="148" alt="AwakeLid icon">
</p>

<h1 align="center">AwakeLid</h1>

<p align="center">
  <b>Close the lid. Keep working.</b><br>
  A native macOS menu-bar app that keeps your Mac awake with the lid closed,<br>
  so terminals, AI coding agents, builds, SSH and Tailscale keep running and stay reachable.
</p>

<p align="center">
  <a href="https://github.com/YOUR_GITHUB_USERNAME/AwakeLid/actions/workflows/ci.yml"><img alt="CI" src="https://github.com/YOUR_GITHUB_USERNAME/AwakeLid/actions/workflows/ci.yml/badge.svg"></a>
  <img alt="macOS 13+" src="https://img.shields.io/badge/macOS-13%2B-black">
  <img alt="Apple Silicon + Intel" src="https://img.shields.io/badge/Apple%20Silicon%20%2B%20Intel-universal-blue">
  <a href="LICENSE"><img alt="MIT" src="https://img.shields.io/badge/license-MIT-green"></a>
</p>

<!-- Screenshots: add docs/screenshots/panel.png and settings.png from a real build (see docs/RELEASING.md). -->

---

## Why

A MacBook sleeps the moment you close the lid, unless an external display, keyboard and
charger are attached. That stops everything you left running: a Claude Code or Cursor
agent mid-task, a build, a download, the SSH session you meant to reach later over
Tailscale.

`sudo pmset -a disablesleep 1` fixes it, but it's a root command you have to remember to
undo. AwakeLid turns it into **one switch with guard rails**. → [Why it exists](docs/CASE_STUDY.md)

## Features

- **Native Mac design.** A Control Center-style panel in the menu bar, a System Settings-style Settings window and a short welcome tour. Standard switches, segmented controls and SF Symbols. Follows light/dark mode and accessibility settings.
- **Lid-closed awake.** Terminal, Claude Code, Cursor, VS Code, Docker, tmux, SSH and Tailscale keep running.
- **Any length.** Until you turn it off, 1, 2, 4 or 8 hours, or a **custom length** (1 minute to 24 hours). Live countdown with progress, optional time left in the menu bar.
- **Safety auto-off.** Battery floor (default 10%), too hot, optional "when unplugged".
- **Display off under the lid.** Saves battery and heat; skipped with an external monitor.
- **Crash-safe.** A watchdog restores sleep if the app dies; the next launch cleans up leftovers.
- **Quit = back to normal.** Turning off or quitting always restores stock macOS sleep.
- **Optional password-free control.** One sudoers rule that allows *only* `pmset -a disablesleep 0/1`, validated by macOS before it's saved. Removable in Settings.
- **Remote control.** `open "awakelid://off"` from an SSH session.
- **Small and auditable.** Swift + SwiftUI, no dependencies, no network access, no telemetry.

## Install

### Download
Get `AwakeLid-x.y.z.dmg` (or `.zip`) from [Releases](https://github.com/YOUR_GITHUB_USERNAME/AwakeLid/releases)
and drag **AwakeLid** to **Applications**.

> Until releases are notarized, macOS may say the app "can't be checked". Right-click
> AwakeLid → **Open** → **Open** once.

### Homebrew
```bash
brew install --cask YOUR_GITHUB_USERNAME/tap/awakelid
```

### Build from source
Requires macOS 13+ and Xcode or the Command Line Tools (`xcode-select --install`).
```bash
git clone https://github.com/YOUR_GITHUB_USERNAME/AwakeLid.git
cd AwakeLid
make install        # universal build → /Applications → opens it
```
Have older copies around? `make cleanup` quits them safely, restores sleep and moves them to the Trash.

## Using AwakeLid

1. Click the 🌙 icon in the menu bar.
2. Pick a length: **∞ · 1h · 2h · 4h · 8h · Custom**.
3. Turn on the switch. The card turns green and shows the time left.
4. Close the lid. Connect from anywhere. Turn the switch off when you're done.

The first time, AwakeLid offers **password-free control**. Accept it if you want timers,
battery and heat auto-off to work while nobody is at the keyboard.

| Settings pane | What's there |
|---|---|
| General | Default length, custom length, menu-bar countdown, Open at Login, remote-control commands |
| Safety | Battery floor, unplugged, overheating, display off under the lid |
| Permissions | Password-free control on/off, exactly what it allows |
| About | Version, source code, issues, license |

### Remote control (SSH / Tailscale)
```bash
open "awakelid://on"             # uses the selected length
open "awakelid://on?minutes=90"  # 1–1440 minutes
open "awakelid://off"
open "awakelid://toggle"
```
URL commands never show a password dialog (nobody would be there to answer it), so they
need password-free control.

## How it works

```
 switch / awakelid:// URL
            │
            ▼
   ┌───────────────────┐   sudo -n (password-free rule)   ┌──────────────────────────┐
   │  AwakeController  │ ──────────── or ───────────────► │ pmset -a disablesleep 1  │
   │  state + 2 s loop │   macOS admin dialog              │ (no system sleep at all) │
   └───────────────────┘                                  └──────────────────────────┘
      ├─ SafetyPolicy says stop ──► disablesleep 0 (never prompts)
      ├─ lid just closed ─────────► pmset displaysleepnow (no root)
      └─ every 30 s: re-read pmset -g
   helpers while on: caffeinate -ims -w <pid> · watchdog that restores sleep if the app dies
```
Details: [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md)

## Compatibility

| Mac | Status |
|---|---|
| MacBook Pro, Apple Silicon | ✅ Verified |
| MacBook Air / Pro, Apple Silicon (M1–M4 family), macOS 13–26 | Expected. Reports welcome |
| MacBook Air / Pro, Intel (2016–2020), macOS 13+ | Expected (universal binary). Reports welcome |
| Mac mini / iMac / Studio / Pro | Works as a plain keep-awake switch (no lid) |
| macOS 12 or older | Not supported |

Full matrix and a 2-minute self-test: [docs/COMPATIBILITY.md](docs/COMPATIBILITY.md).

## Safety and privacy

- Root is used for exactly one thing: `pmset -a disablesleep 0|1` (plus installing/removing the optional rule, which you approve in macOS's own dialog).
- AwakeLid never sees your password, makes no network connections and collects nothing.
- Settings live in `~/Library/Preferences/io.github.awakelid.AwakeLid.plist`.
- Don't run a closed laptop inside a bag. The heat cut-off is a safety net, not permission.

## FAQ

**Will the screen stay lit under the lid?** No. By default the display turns off when the lid closes (unless an external monitor is connected).

**Screen Sharing shows a black screen.** Expected with the lid closed. SSH, Claude Code remote and Cursor/VS Code remote work normally.

**Does it survive a restart?** The `disablesleep` flag can persist. Turn on **Open at Login** so AwakeLid cleans up at startup, or run `sudo pmset -a disablesleep 0`.

**How is this different from caffeinate, KeepingYouAwake or Amphetamine?** `caffeinate` and KeepingYouAwake prevent idle sleep, not lid-close sleep. Amphetamine is excellent and does far more, but isn't open source. AwakeLid does one job, natively, in code you can read in an afternoon.

## Uninstall
```bash
make uninstall
```
Quits the app, restores sleep, removes the password-free rule and preferences, and moves the app to the Trash.

## Contributing
Issues and focused pull requests are welcome: see [CONTRIBUTING.md](CONTRIBUTING.md).
AI coding agents pick up [AGENTS.md](AGENTS.md) and [CLAUDE.md](CLAUDE.md) automatically ([why](docs/MEMORY_FILES.md)).

## License
[MIT](LICENSE) © The AwakeLid Authors. Maintained by the people in [MAINTAINERS.md](MAINTAINERS.md).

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
  <a href="https://github.com/theyasirahmad/awake-lid/actions/workflows/ci.yml"><img alt="CI" src="https://github.com/theyasirahmad/awake-lid/actions/workflows/ci.yml/badge.svg"></a>
  <img alt="macOS 13+" src="https://img.shields.io/badge/macOS-13%2B-black">
  <img alt="Apple Silicon + Intel" src="https://img.shields.io/badge/Apple%20Silicon%20%2B%20Intel-universal-blue">
  <a href="LICENSE"><img alt="MIT" src="https://img.shields.io/badge/license-MIT-green"></a>
</p>

<!-- Screenshots: add docs/screenshots/panel.png and settings.png from a real build (see docs/RELEASING.md). -->

---

## Background

AwakeLid started with a dead session. An AI coding agent was halfway through a refactor,
it was time to leave, so the laptop got closed and left on the desk. Checking in later
from a phone over Tailscale, there was nothing to connect to: the Mac had gone to sleep
40 minutes earlier, and the agent's work had stopped with it.

That's how macOS is designed. A MacBook sleeps the moment you close the lid unless it's
in clamshell mode, which needs an external display, a keyboard **and** a charger. On the
sofa or on the move you have none of those, so everything you left running stops: a
Claude Code or Cursor agent mid-task, a build, a download, the SSH session you meant to
reach later.

The usual fixes don't cover it:

| Option | Why it falls short |
|---|---|
| `caffeinate`, Battery settings | Prevent *idle* sleep only. Closing the lid still sleeps the Mac. |
| `sudo pmset -a disablesleep 1` | Works, but it's a root command you must remember to undo, and nothing tells you it's still on. |
| Existing keep-awake apps | Some are excellent, but closed source or more than needed for something that runs a root command. |

The real risk turned out to be the off switch: not keeping the Mac awake, but
**forgetting to let it sleep again**. The first version, built in one sitting on
6 December 2026, was a single Swift file with one button. A week of daily use showed what
was missing: timers, battery and heat cut-offs, crash recovery, a native interface and a
way for others to install it. AwakeLid 1.0 is that version: **one switch with guard
rails**, in code small enough to read before you trust it with root.

→ The full story, alternatives and design decisions: [docs/CASE_STUDY.md](docs/CASE_STUDY.md)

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
Get `AwakeLid-x.y.z.dmg` (or `.zip`) from [Releases](https://github.com/theyasirahmad/awake-lid/releases)
and drag **AwakeLid** to **Applications**.

> No release has been published yet. Until then, build from source (below).
> Until releases are notarized, macOS may say the app "can't be checked". Right-click
> AwakeLid → **Open** → **Open** once.

### Homebrew
Coming with the first release (see [Roadmap](#roadmap)):
```bash
brew install --cask theyasirahmad/tap/awakelid
```

### Build from source
Requires macOS 13+ and Xcode or the Command Line Tools (`xcode-select --install`).
```bash
git clone https://github.com/theyasirahmad/awake-lid.git
cd awake-lid
make install        # universal build → /Applications → opens it
```
Have older copies around? `make cleanup` quits them safely, restores sleep and moves them to the Trash.

## Run locally (development)

### Requirements
- macOS 13 Ventura or later, Apple Silicon or Intel.
- Swift 5.9 or later: full **Xcode**, or just the **Command Line Tools** (`xcode-select --install`).
  The app builds with either. Running `swift test` on a Mac needs full Xcode, because the
  Command Line Tools don't include XCTest (see the Docker option below if you don't have it).
- Optional: [ShellCheck](https://www.shellcheck.net) for `make lint` (`brew install shellcheck`).

### Build and run
```bash
git clone https://github.com/theyasirahmad/awake-lid.git
cd awake-lid
swift build              # quick debug build: does it compile?
make app                 # dist/AwakeLid.app (universal) + dist/AwakeLid-x.y.z.zip
open dist/AwakeLid.app   # run your build without installing it
make install             # or build, copy to /Applications and open
```
Run the `.app` rather than the bare binary from `swift run`: notifications, the
`awakelid://` URL scheme and Open at Login need a real app bundle.

### Tests and checks
```bash
swift test               # core unit tests (needs Xcode on macOS)
docker run --rm -v "$PWD":/src -w /src swift:6.1 swift test   # same tests on Linux, no Xcode needed
make lint                # version consistency + shellcheck
```
CI runs all three on every push and pull request.

### Handy while developing
```bash
pmset -g | grep SleepDisabled      # 1 = keep-awake is on, 0 = normal sleep
log stream --predicate 'subsystem == "io.github.awakelid.AwakeLid"'   # live app logs
make cleanup                       # quit and trash stray copies from earlier builds
sudo pmset -a disablesleep 0       # manual reset if a dev build ever leaves sleep off
```

### Where things live
- `Sources/AwakeLidCore/`: all the risky decisions (pmset parsing, safety policy, sudoers rule, sessions). Pure Foundation and fully unit-tested.
- `Sources/AwakeLid/`: the SwiftUI app (`App/`, `Views/`, `Platform/`). Keep it thin.
- `Tests/AwakeLidCoreTests/`: tests with a fake `pmset` and `sudo`, so nothing touches your real power settings.
- Before changing anything, read the **safety invariants** in [AGENTS.md](AGENTS.md) and [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md).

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

## Roadmap

Ideas, not promises. Anything that touches root, adds a dependency or goes online starts
as an issue and a discussion first (see the safety invariants in [AGENTS.md](AGENTS.md)).

**Next**
- [ ] First tagged release with a DMG and zip (the release workflow is ready).
- [ ] Signed and notarized builds, so the app opens without a warning (needs an Apple Developer ID).
- [ ] Homebrew tap, so `brew install --cask theyasirahmad/tap/awakelid` works.
- [ ] Screenshots and a short demo GIF in this README.
- [ ] Compatibility reports from more Mac models and macOS versions ([how to help](docs/COMPATIBILITY.md)).

**Later**
- [ ] Shortcuts actions and a configurable global hotkey.
- [ ] "Stay awake until this finishes": tie a session to a process (for example a build or an agent run) and turn off automatically when it exits.
- [ ] Translations of the interface.
- [ ] Update checks (Sparkle). This would be AwakeLid's first network access, so it must be opt-in and agreed in an issue first.

Have an idea or a Mac model to report? [Open an issue](https://github.com/theyasirahmad/awake-lid/issues/new/choose).

## Contributing
Issues and focused pull requests are welcome: see [CONTRIBUTING.md](CONTRIBUTING.md).
AI coding agents pick up [AGENTS.md](AGENTS.md) and [CLAUDE.md](CLAUDE.md) automatically ([why](docs/MEMORY_FILES.md)).

## License
[MIT](LICENSE) © The AwakeLid Authors. Maintained by the people in [MAINTAINERS.md](MAINTAINERS.md).

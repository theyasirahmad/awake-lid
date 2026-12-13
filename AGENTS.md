# AGENTS.md

Project memory for AI coding agents (Claude Code, Codex, Cursor, Copilot and others) and
for humans who like a short brief. Read this before changing anything.

## What this is

AwakeLid: a macOS menu-bar app with one button that keeps the Mac awake with the lid
closed (`pmset -a disablesleep 1`) and restores normal sleep on OFF/Quit/crash.
Swift + SwiftUI (with AppKit where needed), no third-party dependencies. macOS 13+, universal binary.

## Commands

```bash
swift build                 # debug build
swift test                  # unit tests (AwakeLidCore); also run on Linux in CI
scripts/build-app.sh        # dist/AwakeLid.app (arm64 + x86_64) + zip
scripts/install.sh          # build + install to /Applications + open
scripts/cleanup-duplicates.sh --yes   # remove old/duplicate copies first
make lint                   # version consistency + shellcheck
python3 scripts/generate_icon.py      # regenerate icon (cairocffi + pillow)
```

## Layout

- `Sources/AwakeLidCore/`: pure logic, **no AppKit/IOKit imports**. Everything risky lives here and is tested.
- `Sources/AwakeLid/`: the macOS app. `App/` (lifecycle, controller, windows), `Views/` (SwiftUI), `Platform/` (IOKit, admin dialog, notifications). Every file is wrapped in `#if os(macOS)` so the package builds on Linux.
- `Tests/AwakeLidCoreTests/`: XCTest with `FakeSystem` (fake pmset + sudo).
- Details: `docs/ARCHITECTURE.md`.

## Safety invariants (must never break)

1. **Sleep always comes back.** OFF, Quit, timer, battery floor, heat, crash (watchdog) and next-launch recovery must all end with `disablesleep 0`.
2. **The sudoers rule allows exactly** `/usr/bin/pmset -a disablesleep 0` and `/usr/bin/pmset -a disablesleep 1`, for the current user only, validated with `visudo -c` before install. Never add commands, wildcards, `ALL`, or other users.
3. **Background paths never show a password dialog** (`allowPrompt: false`): safety stops, URL scheme commands, shutdown. Only direct user clicks may prompt.
4. **Verify, don't assume.** After changing pmset, re-read `pmset -g` (`SleepController` does this).
5. **The watchdog may only restore sleep**, never disable it.
6. **No network access, telemetry or analytics.** No new dependencies without an issue first.
7. Run commands with `Process` + argument arrays. No shell string building from user input.

## Conventions

- Swift 5 language mode, 4-space indent, `final class` by default, `@MainActor` on the controller, delegate and window code.
- **UI must look native**: standard SwiftUI controls (Toggle .switch, segmented Picker, grouped Form), system colors, SF Symbols, `IconTile` for list icons. No custom-drawn controls. The only brand color is `Theme.awakeGradient` for the "awake" state.
- Every interactive element needs an accessibility label if its text isn't self-explanatory.
- Never put personal names, machine names, local paths or company names in code. Credits belong in MAINTAINERS.md.
- Keep files small and single-purpose. New logic goes in Core with a test.
- User-facing text: short, plain English, no jargon ("Turned off because the battery reached 10%.").
- Versions live in three places: `Resources/Info.plist`, `AppInfo.swift`, `CHANGELOG.md`. `scripts/check-version.sh` enforces this.

## Before you finish a change

- `swift test` passes and `make lint` is clean.
- If you touched the app layer, build with `scripts/build-app.sh` on a Mac and run the manual test plan in `docs/RELEASING.md`.
- Update `CHANGELOG.md` under "Unreleased".

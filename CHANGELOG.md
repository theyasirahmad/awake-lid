# Changelog

All notable changes to this project are documented here.
Format: [Keep a Changelog](https://keepachangelog.com/en/1.1.0/). Versions: [SemVer](https://semver.org/).

## [Unreleased]

### Added
- README: background story, "Run locally (development)" guide and a roadmap.

### Changed
- Repository links, CODEOWNERS, maintainers and the Homebrew template now point to `github.com/theyasirahmad/awake-lid`.

### Fixed
- CI and release workflows run on `macos-latest` (GitHub retired the `macos-14` runner, so the macOS job never started) and use `actions/checkout@v5`.
- Builds with the Command Line Tools alone: the welcome tour no longer uses the `@State` macro, whose plugin ships only with Xcode. Behaviour is unchanged.
- `scripts/build-app.sh` keeps each architecture's binary separate, so universal builds no longer fail with "same architectures found" (newer SwiftPM writes every arch to the same folder).

## [1.0.0] - 2026-12-13

First public release.

### Added
- Native SwiftUI interface: Control Center-style menu-bar panel with a switch, live status card and progress; System Settings-style Settings window (General, Safety, Permissions, About); three-step welcome tour.
- App icon (all macOS sizes).
- Session length: until off, 1, 2, 4, 8 hours, or custom (1 min to 24 h), with an optional menu-bar countdown.
- Safety auto-off: battery floor (default 10%), high temperature, optional "when unplugged".
- Built-in display turns off when the lid closes (skipped with an external monitor).
- Crash safety: watchdog restores sleep if the app dies; startup recovery of leftover state.
- Optional passwordless mode: sudoers rule limited to `pmset -a disablesleep 0/1`, validated with `visudo`.
- `awakelid://on|off|toggle` URL scheme for remote/scripted control.
- Open at Login, notifications, single-instance guard, quits older builds automatically.
- Universal binary (Apple Silicon + Intel), Swift package with a testable core and 30 unit tests.
- Scripts: build, install, uninstall, duplicate cleanup, DMG, notarization, version check.
- CI (macOS + Linux), release workflow, Homebrew cask template, docs, AGENTS.md/CLAUDE.md.

### Changed
- Requires macOS 13 Ventura or later.
- Bundle identifier is now `io.github.awakelid.AwakeLid`.

## [0.1.0] - 2026-12-06

Private prototype: one button, `pmset disablesleep`, `caffeinate`, auto-off at 10% battery.

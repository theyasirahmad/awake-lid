# Architecture

## Layout

```
Package.swift
Sources/
  AwakeLidCore/            pure Foundation, no AppKit (unit-tested, also on Linux)
    AppInfo.swift          name, version, bundle id, URLs, legacy ids
    CommandRunner.swift    Process wrapper (no shell) + protocol for fakes
    Pmset.swift            pmset arguments + `pmset -g` parser
    SudoersRule.swift      the optional two-command rule + username validation
    SafetyPolicy.swift     when must an active session stop?
    Session.swift          duration choices (+ custom), countdown/progress, awakelid:// URL commands
    SleepController.swift  set/verify disablesleep (sudo -n → admin dialog), watchdog script
  AwakeLid/                the macOS app (SwiftUI + AppKit + IOKit)
    main.swift             launches the SwiftUI app (keeps the package buildable on Linux)
    App/
      AwakeLidApp.swift    SwiftUI App: MenuBarExtra (window style) + menu-bar label
      AppDelegate.swift    URL events, single instance, welcome, quit/shutdown hooks
      AwakeController.swift  single source of truth: state, actions, 2 s loop, recovery, helpers
      Preferences.swift    UserDefaults keys shared with @AppStorage
      WindowManager.swift  Settings / Welcome windows; Dock icon only while a window is open
    Views/
      MenuBarView.swift    Control Center-style panel: switch, status card, durations, status rows
      SettingsView.swift   System Settings-style window: General, Safety, Permissions, About
      WelcomeView.swift    three-step first-run tour
      Components.swift     theme, icon tiles, rows, custom-length stepper, notices
    Platform/
      SystemMonitor.swift  battery, thermal state, lid (AppleClamshellState), external display
      Privileges.swift     admin dialog (NSAppleScript) + sudoers install/remove
      Notifier.swift       banners when AwakeLid turns itself off
Tests/AwakeLidCoreTests/   XCTest, with a fake pmset/sudo "system"
Resources/                 Info.plist, AppIcon.icns, iconset, entitlements
scripts/                   build, install, cleanup, uninstall, dmg, notarize, icon, version check
```

## Components

```
      ┌──────────────────┐  ┌──────────────────┐  ┌──────────────────┐
      │ MenuBarView      │  │ SettingsView     │  │ WelcomeView      │   SwiftUI
      └────────┬─────────┘  └────────┬─────────┘  └────────┬─────────┘
               │  @Published state / actions │             │
               ▼                             ▼             ▼
                 ┌──────────────────────────────────────────┐   awakelid:// URLs
                 │ AwakeController (ObservableObject)        │ ◄── via AppDelegate
                 │ isOn · startedAt · endsAt · notice · tick │     (never prompt)
                 └──┬─────────────┬───────────────┬──────────┘
                    │             │               │
        SafetyPolicy (Core)  SystemMonitor   SleepController (Core)
        timer/heat/power     battery, lid,     ├─ sudo -n pmset …   (silent)
                             thermal           └─ AdminPrompt       (macOS dialog)
                                                      │
                                  helpers while ON:   ▼
                                  caffeinate -ims -w PID   watchdog (/bin/sh)
```

## State and lifecycle

| Event | What happens |
|---|---|
| Launch | Single-instance check (quits older builds), then **recovery**: if `sessionActive` is set and sleep is still disabled, restore it. If sleep is disabled by someone else, adopt it as ON. |
| ON (switch) | Offer passwordless mode once → `disablesleep 1` (verified) → `sessionActive = true` → start caffeinate + watchdog |
| Every 2 s while ON | Lid closed now and no external display? → `pmset displaysleepnow`. `SafetyPolicy` says stop? → OFF without prompt |
| Every 30 s | Re-read `pmset -g`; reconcile if something outside AwakeLid changed it |
| OFF | `disablesleep 0` (verified) → `sessionActive = false` → stop helpers |
| Quit | OFF first (silent-only during shutdown) |
| Crash / force quit | Watchdog sees the PID vanish → `sudo -n pmset -a disablesleep 0` (needs passwordless rule). Without the rule, next launch recovers. |

## Real-world scenarios

**Overnight agent run, on the charger.** ON (until off) → close lid → display turns off,
Mac stays awake → you SSH in over Tailscale at 2 a.m. → `open "awakelid://off"` when done.

**Train ride on battery.** ON for 2 h with a 20% floor → battery hits 20% at 1 h 40 m →
AwakeLid restores sleep silently and posts "Turned off because the battery reached 20%."

**Forgot it in a backpack.** Heat rises → thermal state *serious* → AwakeLid turns off
and the Mac sleeps normally. (Still: don't do this.)

**App crashes while ON.** The watchdog notices within 2 s and restores sleep. If the
passwordless rule isn't installed, the next launch restores it (Open at Login helps).

## Why these choices

- **SwiftUI with standard controls**: the app should look and behave like it came with the Mac. No custom-drawn controls; system colors, SF Symbols, Dynamic Type-friendly fonts, VoiceOver labels.
- **MenuBarExtra (window style)**: the same panel style as Control Center and Battery.

- **pmset over IOPMAssertions**: assertions can't block lid-close sleep.
- **Admin dialog over a privileged helper daemon**: less code, nothing left running as root, easy to audit.
- **Verification after every change**: the app never assumes a command worked; it re-reads `pmset -g`.
- **No shell for commands** (`Process` with argument arrays); the only shell is the watchdog's fixed, generated script and the admin dialog's fixed commands.

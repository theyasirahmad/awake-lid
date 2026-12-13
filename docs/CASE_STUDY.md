# Case study: why I built AwakeLid

*Yasir, senior software engineer and software consultant. December 2026.*

## TL;DR

I needed my MacBook to keep working with the lid closed: AI coding agents mid-task,
terminals, remote sessions over Tailscale. The fix is one terminal command, but the real
risk isn't keeping the Mac awake, it's **forgetting to let it sleep again**. I built a
first version in one sitting with Claude, used it, then turned it into a small,
safety-first open-source app: AwakeLid.

---

## 1. The problem

My working day runs on long jobs I don't want to babysit:

- **Claude Code and Cursor agents** working through a task for 30 to 90 minutes.
- **Terminals** with builds, migrations, downloads and test suites.
- **Remote access**: I connect to the laptop from my phone or another machine through
  **Tailscale**, Claude remote access or Cursor remote.

All of this stops the moment I close the lid. macOS only stays awake with the lid shut in
"clamshell mode", which needs an external display, a keyboard/mouse **and** a charger. On
the move or at home on the sofa, I have none of that.

**Real scenario:** an agent is halfway through a refactor, I have to leave, I close the
laptop and put it on the desk. By the time I check from my phone over Tailscale, the Mac
went to sleep 40 minutes earlier and the session is dead.

## 2. What I tried first

| Option | Result |
|---|---|
| `caffeinate -i` | Prevents idle sleep only. Closing the lid still sleeps the Mac. |
| System Settings › Battery/Energy toggles | Cover display-off idle sleep, not lid-close sleep. |
| `sudo pmset -a disablesleep 1` | **Works.** But it's a root command I have to remember to undo, and nothing tells me it's still on. |
| Existing apps (Amphetamine and newer lid-closed tools) | Some are excellent. I wanted something tiny, open source, and simple enough to audit myself, because it runs a root command on my machine. |

The `pmset` route was the right mechanism. What was missing was a **switch I can see**
and **guard rails for when I forget**.

## 3. Version 0.1: built in one sitting (6 Dec 2026)

I described the problem to Claude in plain words: *"one button; when it's on, everything
keeps running with the lid closed; when it's off, all default settings come back."*

The first build was a single Swift file (about 200 lines) with a menu-bar icon, one big
button and `pmset` under the hood. I didn't even type the build commands. I pasted a
prompt into Claude Code on my Mac, and it created the files, compiled the app, installed
it and launched it.

It worked on day one. I closed the lid, connected over Tailscale, and everything was
still running.

## 4. From "works on my Mac" to production-grade (v1.0.0, 13 Dec 2026)

Using it for a week showed me what "done" really meant. Most of the work wasn't the
feature. It was everything around it.

| Gap in v0.1 | What v1.0 does |
|---|---|
| No icon; looked like a script | Proper app icon at all macOS sizes, generated from code |
| Custom-drawn window didn't feel like a Mac app | Rebuilt in SwiftUI with standard controls: Control Center-style menu-bar panel, System Settings-style Settings, a short welcome tour |
| Fixed timer lengths only | Until off, 1/2/4/8 hours, or a custom length from 1 minute to 24 hours, with a live countdown |
| Built-in screen could stay lit under the lid (battery drain, heat) | Turns the display off when the lid closes, unless an external monitor is attached |
| Nothing stopped it if I forgot | Timers, battery floor, overheating cut-off, optional "off when unplugged" |
| A crash would leave sleep disabled forever | Watchdog process restores sleep; startup recovery cleans up leftovers |
| Password prompt every toggle | Optional sudoers rule limited to exactly two commands, validated with `visudo` before install |
| Several copies installed after rebuilds | Single-instance guard, quits old builds, `make cleanup` removes duplicates |
| Apple Silicon only, single file, no tests | Universal binary, Swift package split into a testable core and the app, 34 unit tests |
| No way to share it | CI, tagged releases, DMG, notarization path, Homebrew cask, docs, issue templates |
| AI agents contributing would have to guess the rules | `AGENTS.md` / `CLAUDE.md` with the safety invariants ([why](MEMORY_FILES.md)) |

## 5. Design decisions

**`pmset disablesleep` instead of power assertions.** Power assertions (what `caffeinate`
uses) can't stop lid-close sleep. `disablesleep` can, but it needs root, so the rest of
the design is about handling root carefully.

**macOS admin dialog instead of a privileged helper daemon.** A helper daemon is more
code, harder to audit and has its own update and uninstall problems. The standard admin
dialog means AwakeLid never sees the password. The cost is a prompt, which the optional
two-command sudoers rule removes.

**Safety stops never pop a dialog.** With the lid closed, no one can answer one. A
dialog would block the app and defeat the safety net. Background stops use `sudo -n`
(silent) and, if that isn't possible, send a notification instead.

**Look like it shipped with the Mac.** A tool that changes power settings should feel
trustworthy. Standard SwiftUI controls, system colors and SF Symbols make AwakeLid feel
like part of macOS, and it automatically follows light/dark mode and accessibility settings.

**Pure core, thin UI.** All decisions (when to stop, how to parse `pmset`, what the
sudoers rule may contain, URL commands) live in `AwakeLidCore`, which has no AppKit. That
makes it unit-testable, even on Linux CI.

**No network, no telemetry.** An app that runs root commands should be boring and
inspectable.

## 6. Results

- I use it every day on a MacBook Pro (Apple Silicon). Agents and terminals keep running
  with the lid closed, and the laptop stays reachable over Tailscale.
- The whole app is about 1,300 lines of Swift with no third-party dependencies, so
  anyone can read it before trusting it with root.
- 34 unit tests cover the risky logic: the sudoers rule can't be widened, background stops
  never prompt, the watchdog only ever *restores* sleep.

## 7. What I learned

1. **The dangerous part of a keep-awake tool is the off switch.** Most of v1.0 is about
   making sure the Mac always gets back to normal.
2. **AI got me from idea to working tool in minutes.** Production quality took deliberate
   thinking about failure cases: crashes, shutdowns, forgotten sessions, duplicate installs.
3. **Write the rules down for the next contributor, human or AI.** The memory files mean an
   agent working on this repo knows the safety invariants before it writes a line.

## 8. What's next

- Signed and notarized releases on GitHub, plus a Homebrew tap.
- Automatic updates (Sparkle).
- Shortcuts actions and a configurable global hotkey.
- Compatibility reports from more Mac models (see [COMPATIBILITY.md](COMPATIBILITY.md)).

The current plan lives in the [README roadmap](../README.md#roadmap).

If it saves you a dead agent session, star the repo or open an issue with your Mac model.

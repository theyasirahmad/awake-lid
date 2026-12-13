# Compatibility

AwakeLid is a universal app (Apple Silicon + Intel) for **macOS 13 Ventura and later**.
It relies on `pmset -a disablesleep`, which Apple ships on every Mac but doesn't
officially document. Results can vary by model and macOS version, so this page separates
what has been **verified** from what is **expected**.

## Verified

| Mac | Chip | macOS | Lid-closed awake | Notes |
|---|---|---|---|---|
| MacBook Pro | Apple Silicon | current release (Dec 2026) | ✅ | Daily use by the maintainers. Tailscale, Claude Code, Cursor and Terminal keep running with the lid closed. |

*Add your machine with a pull request or an issue (model, chip, macOS version, result).*

## Expected to work

| Mac family | Chip | macOS | Why we expect it | Status |
|---|---|---|---|---|
| MacBook Air / Pro (2020 and later) | M1, M2, M3, M4 families | 13 to 26 | Same `pmset` mechanism as the verified machine | Needs reports |
| MacBook Air / Pro (2016–2020) | Intel (incl. T2 models) | 13 and later | `disablesleep` has long worked on Intel; app ships x86_64 code | Needs reports |
| Mac mini, iMac, Mac Studio, Mac Pro | any | 13 and later | No lid: works as a plain "don't sleep" switch; lid features stay idle | Needs reports |

## Requirements

- macOS 13 Ventura or later (SwiftUI MenuBarExtra and System Settings-style forms need it).
- Apple Silicon or Intel; releases are universal binaries.
- An administrator account (to approve the sleep change once, or to enable password-free control).

## Works alongside

Anything that runs while the Mac is awake keeps running: Terminal/iTerm, tmux, SSH,
**Tailscale**, Claude Code, Cursor and VS Code remote/tunnels, Docker, downloads, builds,
local LLM servers (e.g. Ollama).

## Known limits

- **Screen Sharing** with the lid closed may show a black or locked screen. Terminal-style remote access is unaffected.
- **Some reports** say `disablesleep` doesn't hold lid-close sleep on certain Apple Silicon + macOS combinations. If that's your Mac, please open an issue with `pmset -g` output so we can document it.
- **Managed Macs** (MDM) may block admin prompts or `/etc/sudoers.d`.
- **Heat**: a closed laptop sheds heat worse. Keep it on a hard surface, never in a bag.
- The `disablesleep` flag can survive a restart. Enable **Open at Login** so AwakeLid cleans up, or run `sudo pmset -a disablesleep 0`.

## How to test your Mac (2 minutes)

1. Plug in, open AwakeLid, turn the switch **on**.
2. In Terminal: `pmset -g | grep SleepDisabled` should print `SleepDisabled 1`.
3. Start `ping -i 5 1.1.1.1 | while read l; do echo "$(date +%T) $l"; done > ~/awakelid-test.log`, close the lid for 5 minutes, open it.
4. `tail ~/awakelid-test.log`: timestamps with no gap mean it works.
5. Turn the switch **off**; `pmset -g | grep SleepDisabled` should print `0` or nothing.

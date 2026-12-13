# Security policy

## What runs as root

AwakeLid runs only these commands with administrator rights, each one after you approve the
standard macOS dialog (or through the optional rule below):

- `/usr/bin/pmset -a disablesleep 1` and `/usr/bin/pmset -a disablesleep 0`
- When you enable "Don't ask for password": `visudo -c` on a generated file, then installing it to `/etc/sudoers.d/awakelid` (mode 0440, root:wheel)
- When you disable it: `rm -f /etc/sudoers.d/awakelid`

The rule grants your user exactly the two `pmset disablesleep` commands, nothing else.
Usernames are validated so a crafted name can't widen it (see `SudoersRule.swift` and its tests).

AwakeLid never sees your password, makes no network connections and collects no data.

## Supported versions

| Version | Supported |
|---|---|
| 1.x | ✅ |
| < 1.0 | ❌ (private prototype) |

## Reporting a vulnerability

Please report privately via **GitHub Security Advisories**
(https://github.com/YOUR_GITHUB_USERNAME/AwakeLid/security/advisories/new), not a public issue.
You'll get a reply within a few days. Please include macOS version, steps and impact.

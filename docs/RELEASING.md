# Releasing

## One-time: before the first public release

1. Replace `YOUR_GITHUB_USERNAME` everywhere:
   ```bash
   grep -rl YOUR_GITHUB_USERNAME . --exclude-dir=.build | xargs sed -i '' 's/YOUR_GITHUB_USERNAME/<your-username>/g'
   ```
2. Fill in MAINTAINERS.md and .github/CODEOWNERS with your GitHub username.
3. (Optional) Change the bundle id `io.github.awakelid.AwakeLid` to `io.github.<your-username>.AwakeLid`
   in `Resources/Info.plist`, `Sources/AwakeLidCore/AppInfo.swift`, `scripts/*.sh` and the cask.
4. Create the GitHub repo, push, and check that CI is green.
5. For releases that open without warnings on other people's Macs you need an
   **Apple Developer Program** membership (Developer ID certificate + notarization).
   Without it, releases still work; users right-click → Open the first time.

## GitHub secrets (optional, for signed + notarized releases)

| Secret | Value |
|---|---|
| `DEVELOPER_ID_CERT_P12_BASE64` | `base64 -i DeveloperID.p12` |
| `DEVELOPER_ID_CERT_PASSWORD` | password of that .p12 |
| `DEVELOPER_ID_NAME` | `Developer ID Application: Your Name (TEAMID)` |
| `NOTARY_APPLE_ID`, `NOTARY_TEAM_ID`, `NOTARY_APP_PASSWORD` | Apple ID, team id, app-specific password |

## Every release

1. Move "Unreleased" items in `CHANGELOG.md` under a new `## [x.y.z] - YYYY-MM-DD`.
2. Bump `CFBundleShortVersionString` (and `CFBundleVersion`) in `Resources/Info.plist` and `version` in `AppInfo.swift`.
3. `make lint && swift test`
4. Run the **manual test plan** below on a real Mac.
5. `git tag vX.Y.Z && git push --tags`. The Release workflow builds, signs/notarizes if secrets exist, and publishes zip, dmg and SHA256SUMS.
6. Update `packaging/homebrew/awakelid.rb` (version + sha256) in your tap.

## Manual test plan

- [ ] Fresh install: welcome tour appears; icon looks right in Finder, Dock (while a window is open) and About.
- [ ] Panel: switch, status card, segmented lengths, Custom shows hour/minute steppers; light and dark mode both look right.
- [ ] Settings window: all four panes; toggles persist after relaunch.
- [ ] Turn the switch on: admin dialog (or none with password-free control); `pmset -g | grep SleepDisabled` → 1.
- [ ] Password-free offer appears once (welcome or first switch-on); after enabling, `sudo -n /usr/bin/pmset -a disablesleep 0` works and `sudo -n pmset -g sched` is refused.
- [ ] Close the lid for 5 minutes on battery: SSH/Tailscale still reachable; built-in display is off.
- [ ] Timer 1 h (or `open "awakelid://on?minutes=1"`): turns off by itself, notification shown.
- [ ] Battery floor: set to a value above current charge, unplug: turns off.
- [ ] Quit while ON → `SleepDisabled` back to 0.
- [ ] `kill -9` the app while ON (passwordless enabled) → within ~2 s `SleepDisabled` 0.
- [ ] Launch a second copy → it hands off and exits.
- [ ] VoiceOver reads the switch, status card and rows sensibly.
- [ ] Take fresh screenshots for README (docs/screenshots/panel.png, settings.png).
- [ ] `open "awakelid://on"` / `off` / `toggle` from Terminal.
- [ ] Open at Login on/off (macOS 13+).
- [ ] `scripts/uninstall.sh` leaves no app, no rule, `SleepDisabled` 0.

#!/bin/bash
# Removes AwakeLid completely and puts the Mac back to stock sleep behaviour.
#   - quits the app (its quit handler restores sleep)
#   - makes sure `pmset disablesleep` is 0
#   - removes the optional /etc/sudoers.d/awakelid rule
#   - deletes preferences and moves the app to the Trash
set -eo pipefail

BUNDLE_ID="io.github.awakelid.AwakeLid"

if [ "$(osascript -e "application id \"$BUNDLE_ID\" is running" 2>/dev/null)" = "true" ]; then
  echo "==> Quitting AwakeLid"
  osascript -e "tell application id \"$BUNDLE_ID\" to quit" >/dev/null 2>&1 || true
  sleep 2
fi

if pmset -g | grep -Eq '^[[:space:]]*SleepDisabled[[:space:]]+1'; then
  echo "==> Restoring normal sleep"
  sudo -n /usr/bin/pmset -a disablesleep 0 2>/dev/null || sudo /usr/bin/pmset -a disablesleep 0
fi

if [ -e /etc/sudoers.d/awakelid ]; then
  echo "==> Removing the passwordless rule (/etc/sudoers.d/awakelid)"
  sudo rm -f /etc/sudoers.d/awakelid
fi

defaults delete "$BUNDLE_ID" >/dev/null 2>&1 || true

for APP in /Applications/AwakeLid.app "$HOME/Applications/AwakeLid.app"; do
  if [ -d "$APP" ]; then
    echo "==> Moving $APP to the Trash"
    mv "$APP" "$HOME/.Trash/AwakeLid-$(date +%Y%m%d-%H%M%S).app" 2>/dev/null || rm -rf "$APP"
  fi
done

echo "AwakeLid removed. Sleep settings are back to normal."

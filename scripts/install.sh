#!/bin/bash
# Builds AwakeLid, installs it to /Applications (or ~/Applications) and opens it.
#   scripts/install.sh            build + install
#   scripts/install.sh --no-build install the existing dist/AwakeLid.app
set -eo pipefail
cd "$(dirname "$0")/.."

BUNDLE_ID="io.github.awakelid.AwakeLid"
[ "$1" = "--no-build" ] || scripts/build-app.sh

APP="dist/AwakeLid.app"
[ -d "$APP" ] || { echo "No $APP. Run scripts/build-app.sh first."; exit 1; }

# Quit a running copy normally so its quit handler restores sleep first.
if [ "$(osascript -e "application id \"$BUNDLE_ID\" is running" 2>/dev/null)" = "true" ]; then
  echo "==> Quitting the running AwakeLid"
  osascript -e "tell application id \"$BUNDLE_ID\" to quit" >/dev/null 2>&1 || true
  for _ in 1 2 3 4 5 6 7 8 9 10; do
    [ "$(osascript -e "application id \"$BUNDLE_ID\" is running" 2>/dev/null)" = "true" ] || break
    sleep 1
  done
fi

DEST="/Applications"
[ -w "$DEST" ] || DEST="$HOME/Applications"
mkdir -p "$DEST"
echo "==> Installing to $DEST/AwakeLid.app"
rm -rf "$DEST/AwakeLid.app"
ditto "$APP" "$DEST/AwakeLid.app"
xattr -dr com.apple.quarantine "$DEST/AwakeLid.app" 2>/dev/null || true

open "$DEST/AwakeLid.app"
echo "Done. Look for the moon icon in the menu bar."

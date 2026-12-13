#!/bin/bash
# Wraps dist/AwakeLid.app in a drag-to-Applications disk image: dist/AwakeLid-<version>.dmg
set -eo pipefail
cd "$(dirname "$0")/.."

[ -d dist/AwakeLid.app ] || scripts/build-app.sh
VERSION="$(/usr/libexec/PlistBuddy -c 'Print CFBundleShortVersionString' Resources/Info.plist)"
DMG="dist/AwakeLid-$VERSION.dmg"

STAGE="$(mktemp -d)"
ditto dist/AwakeLid.app "$STAGE/AwakeLid.app"
ln -s /Applications "$STAGE/Applications"
rm -f "$DMG"
hdiutil create -volname "AwakeLid $VERSION" -srcfolder "$STAGE" -ov -format UDZO "$DMG" >/dev/null
rm -rf "$STAGE"

if [ -n "$DEVELOPER_ID" ]; then
  codesign --force --timestamp --sign "$DEVELOPER_ID" "$DMG"
fi
echo "DMG:    $DMG"
echo "SHA256: $(shasum -a 256 "$DMG" | cut -d' ' -f1)"

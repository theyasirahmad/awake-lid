#!/bin/bash
# Notarizes and staples a Developer ID build so other people can open it without
# Gatekeeper warnings. Needs a paid Apple Developer account.
#
# One-time setup:
#   xcrun notarytool store-credentials awakelid-notary \
#       --apple-id you@example.com --team-id TEAMID --password <app-specific-password>
# Then:
#   DEVELOPER_ID="Developer ID Application: Your Name (TEAMID)" scripts/build-app.sh
#   NOTARY_PROFILE=awakelid-notary scripts/notarize.sh
set -eo pipefail
cd "$(dirname "$0")/.."

: "${NOTARY_PROFILE:?Set NOTARY_PROFILE to the name used with 'xcrun notarytool store-credentials'}"
VERSION="$(/usr/libexec/PlistBuddy -c 'Print CFBundleShortVersionString' Resources/Info.plist)"
ZIP="dist/AwakeLid-$VERSION.zip"
[ -f "$ZIP" ] || { echo "Missing $ZIP. Build with DEVELOPER_ID set first."; exit 1; }

echo "==> Submitting $ZIP"
xcrun notarytool submit "$ZIP" --keychain-profile "$NOTARY_PROFILE" --wait
xcrun stapler staple dist/AwakeLid.app

echo "==> Re-zipping the stapled app"
rm -f "$ZIP"
ditto -c -k --keepParent dist/AwakeLid.app "$ZIP"

if [ -f "dist/AwakeLid-$VERSION.dmg" ]; then
  echo "==> Rebuilding and notarizing the DMG"
  scripts/make-dmg.sh
  xcrun notarytool submit "dist/AwakeLid-$VERSION.dmg" --keychain-profile "$NOTARY_PROFILE" --wait
  xcrun stapler staple "dist/AwakeLid-$VERSION.dmg"
fi

spctl --assess --type execute --verbose dist/AwakeLid.app
echo "Notarized. SHA256 of zip: $(shasum -a 256 "$ZIP" | cut -d' ' -f1)"

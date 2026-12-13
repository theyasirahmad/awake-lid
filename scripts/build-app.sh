#!/bin/bash
# Builds dist/AwakeLid.app as a universal binary (Apple Silicon + Intel) and
# dist/AwakeLid-<version>.zip, ready to share.
#
#   scripts/build-app.sh
#
# Signing:
#   - default: ad-hoc signature (fine for your own Mac and for local builds)
#   - DEVELOPER_ID="Developer ID Application: Your Name (TEAMID)" scripts/build-app.sh
#     signs with your Apple Developer ID + hardened runtime (needed for notarization)
set -eo pipefail
cd "$(dirname "$0")/.."
ROOT="$(pwd)"

if ! command -v swift >/dev/null 2>&1; then
  echo "Swift is not installed. Run:  xcode-select --install   then try again."
  exit 1
fi

VERSION="$(/usr/libexec/PlistBuddy -c 'Print CFBundleShortVersionString' Resources/Info.plist)"
DIST="$ROOT/dist"
APP="$DIST/AwakeLid.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"

# Keep local folder names (e.g. /Users/<you>/...) out of the binary.
FLAGS=()
if swiftc -help-hidden 2>/dev/null | grep -q -- '-file-prefix-map'; then
  FLAGS=(-Xswiftc -file-prefix-map -Xswiftc "$ROOT=AwakeLid")
fi

BINARIES=()
# Copy each arch's binary aside right away: newer SwiftPM uses the same output
# folder for every arch, so the next build would overwrite (or delete) it.
ARCH_TMP="$(mktemp -d)"
trap 'rm -rf "$ARCH_TMP"' EXIT
for ARCH in arm64 x86_64; do
  echo "==> Building for $ARCH"
  if swift build -c release --arch "$ARCH" --product AwakeLid "${FLAGS[@]}"; then
    cp "$(swift build -c release --arch "$ARCH" "${FLAGS[@]}" --show-bin-path)/AwakeLid" "$ARCH_TMP/AwakeLid-$ARCH"
    BINARIES+=("$ARCH_TMP/AwakeLid-$ARCH")
  elif [ "$ARCH" = "x86_64" ] && [ ${#BINARIES[@]} -gt 0 ]; then
    echo "    Could not cross-compile for Intel on this machine; building Apple Silicon only."
  else
    echo "Build failed."
    exit 1
  fi
done

echo "==> Assembling AwakeLid.app ($VERSION)"
lipo -create "${BINARIES[@]}" -output "$APP/Contents/MacOS/AwakeLid"
strip -x "$APP/Contents/MacOS/AwakeLid"
cp Resources/Info.plist "$APP/Contents/Info.plist"
printf 'APPL????' > "$APP/Contents/PkgInfo"
if [ -f Resources/AppIcon.icns ]; then
  cp Resources/AppIcon.icns "$APP/Contents/Resources/AppIcon.icns"
else
  iconutil -c icns Resources/AppIcon.iconset -o "$APP/Contents/Resources/AppIcon.icns"
fi

if [ -n "$DEVELOPER_ID" ]; then
  echo "==> Signing with Developer ID"
  codesign --force --options runtime --timestamp \
    --entitlements Resources/AwakeLid.entitlements \
    --sign "$DEVELOPER_ID" "$APP"
else
  echo "==> Ad-hoc signing (set DEVELOPER_ID to sign for distribution)"
  codesign --force --sign - "$APP"
fi
codesign --verify --strict "$APP"

ZIP="$DIST/AwakeLid-$VERSION.zip"
rm -f "$ZIP"
ditto -c -k --keepParent "$APP" "$ZIP"

echo
echo "Built:  $APP"
echo "        architectures: $(lipo -archs "$APP/Contents/MacOS/AwakeLid")"
echo "Zip:    $ZIP"
echo "SHA256: $(shasum -a 256 "$ZIP" | cut -d' ' -f1)"

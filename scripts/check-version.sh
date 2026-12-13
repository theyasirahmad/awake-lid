#!/bin/bash
# Fails if the version in Info.plist, AppInfo.swift and CHANGELOG.md disagree.
# Runs on macOS and Linux (used by CI).
set -eo pipefail
cd "$(dirname "$0")/.."

PLIST="$(grep -A1 CFBundleShortVersionString Resources/Info.plist | tail -1 | sed -E 's/.*<string>(.*)<\/string>.*/\1/')"
CODE="$(grep 'static let version' Sources/AwakeLidCore/AppInfo.swift | sed -E 's/.*"(.*)".*/\1/')"

if [ "$PLIST" != "$CODE" ]; then
  echo "Version mismatch: Info.plist=$PLIST AppInfo.swift=$CODE"
  exit 1
fi
if ! grep -q "^## \[$CODE\]" CHANGELOG.md; then
  echo "CHANGELOG.md has no '## [$CODE]' section"
  exit 1
fi
echo "Version $CODE is consistent."

#!/bin/bash
# Finds every AwakeLid copy on this Mac (older builds and new ones, whatever their
# bundle identifier), quits them safely, makes sure normal sleep is on, and moves
# the copies to the Trash. Run this before installing a fresh build.
#
#   scripts/cleanup-duplicates.sh          list, then ask before moving anything
#   scripts/cleanup-duplicates.sh --yes    no question
#
# Nothing is deleted permanently: copies go to the Trash (or, if the Trash can't be
# written from this terminal, to ~/AwakeLid-old-copies-<date>/).
# The optional /etc/sudoers.d/awakelid rule is kept; new versions use the same rule.
set -eo pipefail

CURRENT_ID="io.github.awakelid.AwakeLid"
REPO="$(cd "$(dirname "$0")/.." && pwd)"
YES=0
case "$1" in --yes|-y) YES=1 ;; esac

bundle_id() {
  /usr/libexec/PlistBuddy -c 'Print CFBundleIdentifier' "$1/Contents/Info.plist" 2>/dev/null || true
}

echo "==> 1/4 Quitting running copies (each restores sleep as it quits)"
# shellcheck disable=SC2009  # ps is needed here: we want each copy's full path
RUNNING="$(ps -axo comm= | grep '/AwakeLid\.app/Contents/MacOS/AwakeLid$' || true)"
if [ -z "$RUNNING" ]; then
  echo "    none running"
else
  echo "$RUNNING" | while IFS= read -r EXE; do
    ID="$(bundle_id "${EXE%/Contents/MacOS/AwakeLid}")"
    if [ -n "$ID" ]; then
      echo "    quitting $ID"
      osascript -e "tell application id \"$ID\" to quit" >/dev/null 2>&1 || true
    fi
  done
  for _ in 1 2 3 4 5 6 7 8 9 10; do
    pgrep -x AwakeLid >/dev/null 2>&1 || break
    sleep 1
  done
  if pgrep -x AwakeLid >/dev/null 2>&1; then
    echo "    a copy did not quit; stopping it"
    pkill -x AwakeLid || true
  fi
fi

echo "==> 2/4 Making sure normal sleep is on"
if pmset -g | grep -Eq '^[[:space:]]*SleepDisabled[[:space:]]+1'; then
  sudo -n /usr/bin/pmset -a disablesleep 0 2>/dev/null || sudo /usr/bin/pmset -a disablesleep 0
  echo "    restored"
else
  echo "    already normal"
fi

echo "==> 3/4 Looking for copies"
LIST="$(mktemp)"
{
  mdfind "kMDItemFSName == 'AwakeLid.app'" 2>/dev/null || true
  for P in /Applications/AwakeLid.app "$HOME/Applications/AwakeLid.app" "$HOME/AwakeLid/AwakeLid.app"; do
    [ -d "$P" ] && echo "$P"
  done
  # Very early builds kept a loose main.swift + build.sh in ~/AwakeLid (no Package.swift).
  OLD="$HOME/AwakeLid"
  if [ -f "$OLD/main.swift" ] && [ -f "$OLD/build.sh" ] && [ ! -f "$OLD/Package.swift" ] && [ "$OLD" != "$REPO" ]; then
    echo "$OLD"
  fi
} | { grep -v -F -e "$REPO/" -e "/.Trash/" || true; } | sort -u > "$LIST"

# Drop entries that live inside a folder already on the list.
FINAL="$(mktemp)"
while IFS= read -r P; do
  [ -e "$P" ] || continue
  SKIP=0
  while IFS= read -r Q; do
    case "$P" in "$Q"/*) SKIP=1 ;; esac
  done < "$LIST"
  if [ $SKIP -eq 0 ]; then echo "$P" >> "$FINAL"; fi
done < "$LIST"

OLD_IDS="$(mktemp)"
if [ ! -s "$FINAL" ]; then
  echo "    no old copies found"
else
  sed 's/^/    /' "$FINAL"
  if [ $YES -eq 0 ]; then
    printf "Move these to the Trash? [y/N] "
    read -r ANSWER
    case "$ANSWER" in y|Y|yes|YES) ;; *) echo "Nothing moved."; exit 0 ;; esac
  fi
  STAMP="$(date +%Y%m%d-%H%M%S)"
  FALLBACK="$HOME/AwakeLid-old-copies-$STAMP"
  N=0
  while IFS= read -r P; do
    N=$((N + 1))
    case "$P" in *.app) bundle_id "$P" >> "$OLD_IDS" ;; esac
    NAME="AwakeLid-old-$STAMP-$N-$(basename "$P")"
    if mv "$P" "$HOME/.Trash/$NAME" 2>/dev/null; then
      echo "    trashed  $P"
    else
      mkdir -p "$FALLBACK"
      if mv "$P" "$FALLBACK/$NAME" 2>/dev/null || sudo mv "$P" "$FALLBACK/$NAME"; then
        echo "    moved    $P -> $FALLBACK/ (delete that folder when you like)"
      fi
    fi
  done < "$FINAL"
fi

echo "==> 4/4 Removing preferences of older builds"
REMOVED=0
while IFS= read -r ID; do
  if [ -n "$ID" ] && [ "$ID" != "$CURRENT_ID" ]; then
    defaults delete "$ID" >/dev/null 2>&1 && { echo "    removed $ID"; REMOVED=1; }
  fi
done < <(sort -u "$OLD_IDS")
[ $REMOVED -eq 1 ] || echo "    none"
rm -f "$LIST" "$FINAL" "$OLD_IDS"

echo "Cleanup done. Install the new build with: scripts/install.sh"

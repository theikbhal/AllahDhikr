#!/bin/bash
# Update your existing AllahDhikr code from a new zip, rebuild and run.
# Usage:  bash scripts/update.sh [path/to/AllahDhikr-vN.zip] [--push]
# - Without a path it uses the newest ~/Downloads/AllahDhikr*.zip
# - Saves your current code first (git commit + .backup/ copy), so nothing is lost.
set -e
DEST=~/workspace/AllahDhikr
ZIP=""; PUSH=0
for a in "$@"; do case "$a" in --push) PUSH=1;; *) ZIP="$a";; esac; done
[ -z "$ZIP" ] && ZIP=$(ls -t ~/Downloads/AllahDhikr*.zip 2>/dev/null | head -1)
[ -f "$ZIP" ] || { echo "❌ No zip found. Pass its path: bash update.sh ~/Downloads/AllahDhikr-v5.zip"; exit 1; }
echo "📦 Using $ZIP"
TMP=$(mktemp -d); unzip -q "$ZIP" -d "$TMP"
SRC="$TMP/AllahDhikr"; [ -d "$SRC/Sources" ] || { echo "❌ Not a valid AllahDhikr zip"; exit 1; }
mkdir -p "$DEST"; cd "$DEST"
if [ -d .git ]; then git add -A && git commit -qm "Backup before update" || true; fi
if [ -d Sources ]; then
  B=".backup/$(date +%Y%m%d-%H%M%S)"; mkdir -p "$B"
  cp -R Sources "$B/"; [ -d scripts ] && cp -R scripts "$B/" || true
  echo "💾 Backup: $DEST/$B"
fi
rsync -a --delete "$SRC/Sources/" Sources/
rsync -a --exclude .git --exclude .build --exclude build --exclude .backup --exclude Sources "$SRC/" ./
echo "⬆️  Updated to $(cat VERSION)"
bash scripts/build.sh
if [ -d .git ]; then
  git add -A && git commit -qm "Update to $(cat VERSION)" || true
  if [ "$PUSH" = 1 ]; then git push; fi
fi
rm -rf "$TMP"

#!/bin/bash
# Builds a drag-to-install "Keychron Lights.dmg" from a built Keychron Lights.app.
# Usage: ./make_dmg.sh [path/to/Keychron Lights.app] [output.dmg]
set -e
HERE="$(cd "$(dirname "$0")" && pwd)"
APP="${1:-$HERE/build/Keychron Lights.app}"
OUT="${2:-$HERE/build/Keychron-Lights.dmg}"
[ -d "$APP" ] || { echo "Keychron Lights.app not found at $APP. Run ./build.sh first."; exit 1; }
STAGE="$(mktemp -d)/stage"
mkdir -p "$STAGE"
ditto "$APP" "$STAGE/Keychron Lights.app"
ln -s /Applications "$STAGE/Applications"
rm -f "$OUT"
hdiutil create -volname "Keychron Lights" -srcfolder "$STAGE" -ov -format UDZO "$OUT" >/dev/null
rm -rf "$(dirname "$STAGE")"
echo "DMG READY: $OUT"

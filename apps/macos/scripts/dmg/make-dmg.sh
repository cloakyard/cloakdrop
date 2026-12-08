#!/usr/bin/env bash
# Build the stylised CloakDrop installer DMG — a drag-to-Applications window with an install guide,
# on the branded background rendered by background.swift.
#
# Usage:
#   scripts/dmg/make-dmg.sh <path/to/CloakDrop.app> [output.dmg]
#
# Defaults the output to ~/Desktop/CloakDrop-Installer.dmg. macOS only (hdiutil, Finder, SetFile).
# Iterate on the artwork in background.swift and on the window layout in the AppleScript below.
# Set DMG_LAYOUT_TEMPLATE to a previously verified installer's .DS_Store to reuse its layout
# without automating Finder. The template must use the same volume name and staged filenames.
set -euo pipefail

HERE="$(cd "$(dirname "$0")" && pwd)"
REPO="$(cd "$HERE/../.." && pwd)"

APP="${1:-}"
OUT="${2:-$HOME/Desktop/CloakDrop-Installer.dmg}"
VOLNAME="CloakDrop"
LAYOUT="${DMG_LAYOUT_TEMPLATE:-}"
python="${DMG_PYTHON:-$REPO/build/dmg-tools/bin/python}"
if [[ -x "$python" && -z "$LAYOUT" && -n "$APP" ]]; then
  exec "$python" "$HERE/make_dmg.py" "$APP" "$OUT"
fi
if [[ -e "$OUT" || -L "$OUT" ]]; then
  echo "Choose a new DMG path." >&2
  exit 2
fi

if [[ -z "$APP" || ! -d "$APP" ]]; then
  echo "usage: $0 <path/to/CloakDrop.app> [output.dmg]" >&2
  exit 1
fi

if [[ -n "$LAYOUT" && ! -f "$LAYOUT" ]]; then
  echo "missing DMG layout template: $LAYOUT" >&2
  exit 1
fi

# Finder addresses the installer by volume name. Never lay out or detach another mounted copy.
if [[ -e "/Volumes/$VOLNAME" ]]; then
  echo "Eject the mounted $VOLNAME installer before building another." >&2
  exit 1
fi

ICON="$HERE/cloakyard-light.webp"
ICNS="$APP/Contents/Resources/AppIcon.icns"

if [[ ! -f "$ICON" ]]; then
  echo "missing DMG masthead icon: $ICON" >&2
  exit 1
fi
if [[ ! -f "$ICNS" ]]; then
  echo "missing app volume icon: $ICNS" >&2
  exit 1
fi
if ! command -v SetFile >/dev/null 2>&1; then
  echo "SetFile is required (install the Xcode command-line tools)" >&2
  exit 1
fi

mkdir -p "$(dirname "$OUT")"
WORK="$(mktemp -d "$(dirname "$OUT")/.installer-XXXXXXXX")"
STAGE="$WORK/stage"
MNT="$WORK/mount"
mkdir -p "$STAGE/.background"
cleanup() {
  [[ -d "$MNT" ]] && hdiutil detach "$MNT" -quiet 2>/dev/null || true
  rm -rf "$WORK"
}
trap cleanup EXIT

echo "▸ Rendering background art…"
swift "$HERE/background.swift" "$STAGE/.background/background.png"
sips -s dpiWidth 144 -s dpiHeight 144 "$STAGE/.background/background.png" >/dev/null
# Keep a version-controlled preview copy next to the source art.
cp "$STAGE/.background/background.png" "$HERE/background.png"

echo "▸ Staging app, guide, Applications alias…"
ditto "$APP" "$STAGE/CloakDrop.app"
cp "$HERE/ReadMe.txt" "$STAGE/Install Guide.txt"
swift "$HERE/guide-icon.swift" "$STAGE/Install Guide.txt"
SetFile -a E "$STAGE/Install Guide.txt"
ln -s /Applications "$STAGE/Applications"
# The volume icon (.VolumeIcon.icns) is written AFTER the Finder pass, not staged here — Finder's
# window management deletes hidden root files it doesn't manage, so a staged copy never survives.

echo "▸ Creating writable DMG…"
RW="$WORK/rw.dmg"
SIZE_MB=$(( $(du -sk "$STAGE" | awk '{print $1}') / 1024 + 40 ))
hdiutil create -srcfolder "$STAGE" -volname "$VOLNAME" -fs HFS+ \
  -format UDRW -size "${SIZE_MB}m" -ov "$RW" >/dev/null

echo "▸ Mounting…"
hdiutil attach -readwrite -noverify -noautoopen -mountpoint "$MNT" "$RW" >/dev/null

# Mark support resources invisible without assigning them icon coordinates. Finder includes even
# invisible off-canvas coordinates in its scrollable extent, so hidden files must remain unplaced.
SetFile -a V "$MNT/.background"
if [[ -d "$MNT/.fseventsd" ]]; then
  SetFile -a V "$MNT/.fseventsd" || true
fi

echo "▸ Laying out the window…"
if [[ -n "$LAYOUT" ]]; then
  cp "$LAYOUT" "$MNT/.DS_Store"
else
osascript <<APPLESCRIPT
tell application "Finder"
  tell disk "$VOLNAME"
    open
    set current view of container window to icon view
    set toolbar visible of container window to false
    set statusbar visible of container window to false
    -- 760x570 content + 32pt Tahoe title bar
    set the bounds of container window to {240, 110, 1000, 712}
    set theView to the icon view options of container window
    set arrangement of theView to not arranged
    set icon size of theView to 96
    set text size of theView to 12
    set shows icon preview of theView to false
    set background picture of theView to file ".background:background.png"
    set position of item "CloakDrop.app" of container window to {204, 282}
    set position of item "Applications" of container window to {556, 282}
    set position of item "Install Guide.txt" of container window to {380, 464}
    update without registering applications
    delay 1
    close
  end tell
end tell
APPLESCRIPT
fi

# Write and hide the volume icon after Finder's layout pass. Adding it earlier can make Finder remove
# the file or clear the custom-volume-icon bit while it updates the window.
cp "$ICNS" "$MNT/.VolumeIcon.icns"
SetFile -a V "$MNT/.background"
if [[ -d "$MNT/.fseventsd" ]]; then
  SetFile -a V "$MNT/.fseventsd" || true
fi
SetFile -a V "$MNT/.VolumeIcon.icns"
SetFile -a C "$MNT"
sync
echo "▸ Detaching…"
hdiutil detach "$MNT" -quiet

echo "▸ Compressing to read-only…"
hdiutil convert "$RW" -format UDZO -imagekey zlib-level=9 -o "$WORK/complete.dmg" >/dev/null
# Publish on the same filesystem. A collision leaves the existing installer untouched.
/usr/bin/python3 -c 'import os, sys; os.link(sys.argv[1], sys.argv[2])' "$WORK/complete.dmg" "$OUT"

echo "✓ Built $OUT ($(du -h "$OUT" | awk '{print $1}'))"

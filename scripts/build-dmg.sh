#!/bin/bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

APP_NAME="OpenCode Go Meter"
EXECUTABLE="OpenCodeGoMeter"
INFO_PLIST="$ROOT/Resources/Info.plist"
APP_DIR="$ROOT/build/$APP_NAME.app"
DIST_DIR="$ROOT/build/release"

VERSION="$(/usr/libexec/PlistBuddy -c "Print :CFBundleShortVersionString" "$INFO_PLIST")"
DMG_NAME="OpenCode-Go-Meter-$VERSION.dmg"
DMG_PATH="$DIST_DIR/$DMG_NAME"
CHECKSUM_PATH="$DMG_PATH.sha256"

WORK_DIR="$(mktemp -d "${TMPDIR:-/tmp}/opencode-go-meter-dmg.XXXXXX")"
SOURCE_DIR="$WORK_DIR/source"
MOUNT_DIR="$WORK_DIR/mount"
MOUNTED=0

cleanup() {
  if [[ "$MOUNTED" == "1" ]]; then
    diskutil eject "$MOUNT_DIR" >/dev/null 2>&1 || true
  fi
  rm -rf "$WORK_DIR"
}
trap cleanup EXIT

./scripts/build-app.sh --universal

mkdir -p "$SOURCE_DIR" "$DIST_DIR"
cp -R "$APP_DIR" "$SOURCE_DIR/$APP_NAME.app"
ln -s /Applications "$SOURCE_DIR/Applications"

rm -f "$DMG_PATH" "$CHECKSUM_PATH"
hdiutil create \
  -quiet \
  -volname "$APP_NAME" \
  -srcfolder "$SOURCE_DIR" \
  -fs HFS+ \
  -format UDZO \
  -imagekey zlib-level=9 \
  -ov \
  "$DMG_PATH"

mkdir -p "$MOUNT_DIR"
hdiutil attach -quiet -readonly -nobrowse -mountpoint "$MOUNT_DIR" "$DMG_PATH"
MOUNTED=1

test -x "$MOUNT_DIR/$APP_NAME.app/Contents/MacOS/$EXECUTABLE"
test -L "$MOUNT_DIR/Applications"
codesign --verify --verbose=2 "$MOUNT_DIR/$APP_NAME.app"

ARCHS="$(lipo -archs "$MOUNT_DIR/$APP_NAME.app/Contents/MacOS/$EXECUTABLE")"
if [[ " $ARCHS " != *" arm64 "* || " $ARCHS " != *" x86_64 "* ]]; then
  echo "Expected a universal binary in the DMG, found: $ARCHS" >&2
  exit 1
fi

diskutil eject "$MOUNT_DIR" >/dev/null
MOUNTED=0

(cd "$DIST_DIR" && shasum -a 256 "$DMG_NAME" > "$DMG_NAME.sha256")

echo "Built: $DMG_PATH"
echo "SHA-256: $(cut -d ' ' -f 1 "$CHECKSUM_PATH")"

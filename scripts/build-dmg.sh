#!/bin/bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

APP_NAME="OpenCode Go Meter"
EXECUTABLE="OpenCodeGoMeter"
INFO_PLIST="$ROOT/Resources/Info.plist"
APP_DIR="$ROOT/build/$APP_NAME.app"
DIST_DIR="$ROOT/build/release"
CODE_SIGN_IDENTITY="${CODE_SIGN_IDENTITY:--}"
NOTARIZE="${NOTARIZE:-0}"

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

notarize_path() {
  local path="$1"
  local result status
  echo "Submitting for notarization: $path"
  result="$(xcrun notarytool submit "$path" \
    --key "$NOTARY_KEY_PATH" \
    --key-id "$NOTARY_KEY_ID" \
    --issuer "$NOTARY_ISSUER_ID" \
    --wait \
    --output-format json)"
  status="$(printf '%s' "$result" | python3 -c 'import json, sys; print(json.load(sys.stdin).get("status", ""))')"
  if [[ "$status" != "Accepted" ]]; then
    printf '%s\n' "$result" >&2
    echo "Notarization failed: $status" >&2
    exit 1
  fi
  xcrun stapler staple "$path"
  xcrun stapler validate "$path"
}

if [[ "$NOTARIZE" == "1" ]]; then
  if [[ "$CODE_SIGN_IDENTITY" == "-" ]]; then
    echo "Notarization requires a Developer ID code signing identity." >&2
    exit 1
  fi
  for var in NOTARY_KEY_PATH NOTARY_KEY_ID NOTARY_ISSUER_ID; do
    if [[ -z "${!var:-}" ]]; then
      echo "Missing required notarization environment variable: $var" >&2
      exit 1
    fi
  done
fi

CODE_SIGN_IDENTITY="$CODE_SIGN_IDENTITY" ./scripts/build-app.sh --universal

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

if [[ "$CODE_SIGN_IDENTITY" != "-" ]]; then
  DMG_SIGN_ARGS=(--force --timestamp --sign "$CODE_SIGN_IDENTITY")
  if [[ -n "${CODE_SIGN_KEYCHAIN:-}" ]]; then
    if [[ -n "${CODE_SIGN_KEYCHAIN_PASSWORD:-}" ]]; then
      security unlock-keychain -p "$CODE_SIGN_KEYCHAIN_PASSWORD" "$CODE_SIGN_KEYCHAIN"
    fi
    DMG_SIGN_ARGS+=(--keychain "$CODE_SIGN_KEYCHAIN")
  fi
  codesign "${DMG_SIGN_ARGS[@]}" "$DMG_PATH"
fi

if [[ "$NOTARIZE" == "1" ]]; then
  notarize_path "$DMG_PATH"
  spctl --assess --type open --context context:primary-signature --verbose=2 "$DMG_PATH"
fi

mkdir -p "$MOUNT_DIR"
hdiutil attach -quiet -readonly -nobrowse -mountpoint "$MOUNT_DIR" "$DMG_PATH"
MOUNTED=1

test -x "$MOUNT_DIR/$APP_NAME.app/Contents/MacOS/$EXECUTABLE"
test -L "$MOUNT_DIR/Applications"
test -d "$MOUNT_DIR/$APP_NAME.app/Contents/Frameworks/Sparkle.framework"
test -f "$MOUNT_DIR/$APP_NAME.app/Contents/Resources/AppIcon.icns"
codesign --verify --deep --strict --verbose=2 "$MOUNT_DIR/$APP_NAME.app"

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

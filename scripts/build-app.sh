#!/bin/bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

APP_NAME="OpenCode Go Meter"
EXECUTABLE="OpenCodeGoMeter"
APP_DIR="$ROOT/build/$APP_NAME.app"

swift build -c release --product "$EXECUTABLE"
BIN_DIR="$(swift build -c release --show-bin-path)"
BIN="$BIN_DIR/$EXECUTABLE"

if [[ ! -x "$BIN" ]]; then
  echo "Build output not found: $BIN" >&2
  exit 1
fi

rm -rf "$APP_DIR"
mkdir -p "$APP_DIR/Contents/MacOS" "$APP_DIR/Contents/Resources"
cp "$BIN" "$APP_DIR/Contents/MacOS/$EXECUTABLE"
cp "$ROOT/Resources/Info.plist" "$APP_DIR/Contents/Info.plist"

codesign --force --sign - "$APP_DIR/Contents/MacOS/$EXECUTABLE" >/dev/null
codesign --force --sign - "$APP_DIR" >/dev/null
codesign --verify --verbose=2 "$APP_DIR"

echo "Built: $APP_DIR"

if [[ "${1:-}" == "--install" ]]; then
  TARGET="/Applications/$APP_NAME.app"
  rm -rf "$TARGET"
  ditto "$APP_DIR" "$TARGET"
  echo "Installed: $TARGET"
  echo "Run: open \"$TARGET\""
else
  echo "Run: open \"$APP_DIR\""
fi

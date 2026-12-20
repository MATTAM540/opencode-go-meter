#!/bin/bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

APP_NAME="OpenCode Go Meter"
EXECUTABLE="OpenCodeGoMeter"
APP_DIR="$ROOT/build/$APP_NAME.app"
INSTALL=0
UNIVERSAL=0

usage() {
  cat <<'EOF'
Usage: ./scripts/build-app.sh [--install] [--universal]

  --install    Copy the built app to /Applications after building.
  --universal  Build a universal binary for Apple silicon and Intel Macs.
  -h, --help   Show this help.
EOF
}

for arg in "$@"; do
  case "$arg" in
    --install) INSTALL=1 ;;
    --universal) UNIVERSAL=1 ;;
    -h|--help) usage; exit 0 ;;
    *) echo "Unknown option: $arg" >&2; usage >&2; exit 2 ;;
  esac
done

BUILD_ARGS=(-c release --product "$EXECUTABLE")
if [[ "$UNIVERSAL" == "1" ]]; then
  BUILD_ARGS+=(--arch arm64 --arch x86_64)
fi

swift build "${BUILD_ARGS[@]}"
BIN_DIR="$(swift build "${BUILD_ARGS[@]}" --show-bin-path)"
BIN="$BIN_DIR/$EXECUTABLE"

if [[ ! -x "$BIN" ]]; then
  echo "Build output not found: $BIN" >&2
  exit 1
fi

if [[ "$UNIVERSAL" == "1" ]]; then
  ARCHS="$(lipo -archs "$BIN")"
  if [[ " $ARCHS " != *" arm64 "* || " $ARCHS " != *" x86_64 "* ]]; then
    echo "Expected a universal binary, found: $ARCHS" >&2
    exit 1
  fi
fi

rm -rf "$APP_DIR"
mkdir -p "$APP_DIR/Contents/MacOS" "$APP_DIR/Contents/Resources"
cp "$BIN" "$APP_DIR/Contents/MacOS/$EXECUTABLE"
cp "$ROOT/Resources/Info.plist" "$APP_DIR/Contents/Info.plist"

codesign --force --sign - "$APP_DIR/Contents/MacOS/$EXECUTABLE" >/dev/null
codesign --force --sign - "$APP_DIR" >/dev/null
codesign --verify --verbose=2 "$APP_DIR"

echo "Built: $APP_DIR"

if [[ "$INSTALL" == "1" ]]; then
  TARGET="/Applications/$APP_NAME.app"
  rm -rf "$TARGET"
  ditto "$APP_DIR" "$TARGET"
  echo "Installed: $TARGET"
  echo "Run: open \"$TARGET\""
else
  echo "Run: open \"$APP_DIR\""
fi

#!/bin/bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

APP_NAME="OpenCode Go Meter"
EXECUTABLE="OpenCodeGoMeter"
APP_DIR="$ROOT/build/$APP_NAME.app"
INSTALL=0
UNIVERSAL=0
CODE_SIGN_IDENTITY="${CODE_SIGN_IDENTITY:--}"

usage() {
  cat <<'EOF'
Usage: ./scripts/build-app.sh [--install] [--universal]

  --install    Copy the built app to /Applications after building.
  --universal  Build a universal binary for Apple silicon and Intel Macs.
  -h, --help   Show this help.

Environment:
  CODE_SIGN_IDENTITY  Codesign identity (default "-" for ad-hoc signing).
                      A Developer ID identity enables the hardened runtime and
                      secure timestamps required for notarization.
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

SPARKLE_FRAMEWORK="$(find "$ROOT/.build/artifacts" -path '*Sparkle.xcframework/*/Sparkle.framework' -type d -print -quit 2>/dev/null || true)"
if [[ -z "$SPARKLE_FRAMEWORK" || ! -d "$SPARKLE_FRAMEWORK" ]]; then
  echo "Embedded Sparkle.framework not found. Run: swift package resolve" >&2
  exit 1
fi

rm -rf "$APP_DIR"
mkdir -p "$APP_DIR/Contents/MacOS" "$APP_DIR/Contents/Resources" "$APP_DIR/Contents/Frameworks"
cp "$BIN" "$APP_DIR/Contents/MacOS/$EXECUTABLE"
cp "$ROOT/Resources/Info.plist" "$APP_DIR/Contents/Info.plist"
cp "$ROOT/Resources/AppIcon.icns" "$APP_DIR/Contents/Resources/AppIcon.icns"
ditto "$SPARKLE_FRAMEWORK" "$APP_DIR/Contents/Frameworks/Sparkle.framework"

SIGN_FLAGS=(--force --sign "$CODE_SIGN_IDENTITY")
if [[ "$CODE_SIGN_IDENTITY" != "-" ]]; then
  SIGN_FLAGS+=(--options runtime --timestamp)
fi
if [[ -n "${CODE_SIGN_KEYCHAIN:-}" ]]; then
  if [[ -n "${CODE_SIGN_KEYCHAIN_PASSWORD:-}" ]]; then
    security unlock-keychain -p "$CODE_SIGN_KEYCHAIN_PASSWORD" "$CODE_SIGN_KEYCHAIN"
  fi
  security list-keychains -d user -s "$CODE_SIGN_KEYCHAIN" $(security list-keychains -d user | tr -d '"')
  SIGN_FLAGS+=(--keychain "$CODE_SIGN_KEYCHAIN")
fi

sign_code() {
  codesign "${SIGN_FLAGS[@]}" "$1" >/dev/null
}

# Sparkle ships nested helper bundles and executables. Sign from the inside out
# so the app's seal covers every nested item.
SPARKLE_BUNDLE="$APP_DIR/Contents/Frameworks/Sparkle.framework/Versions/B"
for nested in "$SPARKLE_BUNDLE/XPCServices"/*.xpc "$SPARKLE_BUNDLE/Updater.app"; do
  if [[ -e "$nested" ]]; then
    sign_code "$nested"
  fi
done
if [[ -f "$SPARKLE_BUNDLE/Autoupdate" ]]; then
  sign_code "$SPARKLE_BUNDLE/Autoupdate"
fi
sign_code "$APP_DIR/Contents/Frameworks/Sparkle.framework"
sign_code "$APP_DIR/Contents/MacOS/$EXECUTABLE"
sign_code "$APP_DIR"

codesign --verify --deep --strict --verbose=2 "$APP_DIR"

echo "Built: $APP_DIR"
echo "Signature: $(codesign -dv --verbose=2 "$APP_DIR" 2>&1 | awk -F= '/^Authority=/{print $2; exit}') (${CODE_SIGN_IDENTITY})"

if [[ "$INSTALL" == "1" ]]; then
  TARGET="/Applications/$APP_NAME.app"
  rm -rf "$TARGET"
  ditto "$APP_DIR" "$TARGET"
  echo "Installed: $TARGET"
  echo "Run: open \"$TARGET\""
else
  echo "Run: open \"$APP_DIR\""
fi

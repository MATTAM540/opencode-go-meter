#!/bin/bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

INFO_PLIST="$ROOT/Resources/Info.plist"
DIST_DIR="$ROOT/build/release"
TAG="${RELEASE_TAG:?Set RELEASE_TAG to the pushed version tag, e.g. v1.3.0}"
REPO_SLUG="${GITHUB_REPOSITORY:-MATTAM540/opencode-go-meter}"
SIGN_UPDATE="${SIGN_UPDATE:-$ROOT/.build/artifacts/sparkle/Sparkle/bin/sign_update}"

VERSION="$(/usr/libexec/PlistBuddy -c "Print :CFBundleShortVersionString" "$INFO_PLIST")"
BUILD="$(/usr/libexec/PlistBuddy -c "Print :CFBundleVersion" "$INFO_PLIST")"
DMG_PATH="$DIST_DIR/OpenCode-Go-Meter-$VERSION.dmg"
APPCAST_PATH="$DIST_DIR/appcast.xml"

if [[ "$TAG" != "v$VERSION" ]]; then
  echo "Tag $TAG does not match Info.plist version $VERSION" >&2
  exit 1
fi
if [[ ! -f "$DMG_PATH" ]]; then
  echo "DMG not found: $DMG_PATH" >&2
  exit 1
fi
if [[ -z "${SPARKLE_PRIVATE_KEY_FILE:-}" || ! -f "$SPARKLE_PRIVATE_KEY_FILE" ]]; then
  echo "Set SPARKLE_PRIVATE_KEY_FILE to the Sparkle EdDSA private key file." >&2
  exit 1
fi
if [[ ! -x "$SIGN_UPDATE" ]]; then
  echo "Sparkle sign_update tool not found: $SIGN_UPDATE" >&2
  exit 1
fi

SIGN_OUTPUT="$("$SIGN_UPDATE" --ed-key-file "$SPARKLE_PRIVATE_KEY_FILE" "$DMG_PATH")"
SIGNATURE="$(printf '%s' "$SIGN_OUTPUT" | sed -nE 's/.*sparkle:edSignature="([^"]+)".*/\1/p')"
LENGTH="$(printf '%s' "$SIGN_OUTPUT" | sed -nE 's/.* length="([0-9]+)".*/\1/p')"
if [[ -z "$SIGNATURE" || -z "$LENGTH" ]]; then
  echo "Could not parse sign_update output: $SIGN_OUTPUT" >&2
  exit 1
fi

DOWNLOAD_URL="${DOWNLOAD_URL_BASE:-https://github.com/$REPO_SLUG/releases/download/$TAG}/$(basename "$DMG_PATH")"
RELEASE_URL="https://github.com/$REPO_SLUG/releases/tag/$TAG"

VERSION="$VERSION" BUILD="$BUILD" SIGNATURE="$SIGNATURE" LENGTH="$LENGTH" \
DOWNLOAD_URL="$DOWNLOAD_URL" RELEASE_URL="$RELEASE_URL" APPCAST_PATH="$APPCAST_PATH" \
python3 - <<'PY'
import os
from datetime import datetime, timezone
from email.utils import format_datetime
from xml.sax.saxutils import escape

v = {k: escape(os.environ[k], {'"': '&quot;'}) for k in [
    'VERSION', 'BUILD', 'SIGNATURE', 'LENGTH', 'DOWNLOAD_URL', 'RELEASE_URL'
]}
pub_date = format_datetime(datetime.now(timezone.utc).replace(microsecond=0))
title = f"OpenCode Go Meter {v['VERSION']}"

xml = f"""<?xml version="1.0" encoding="utf-8"?>
<rss version="2.0" xmlns:sparkle="http://www.andymatuschak.org/xml-namespaces/sparkle" xmlns:dc="http://purl.org/dc/elements/1.1/">
  <channel>
    <title>OpenCode Go Meter</title>
    <link>https://github.com/MATTAM540/opencode-go-meter/releases</link>
    <description>Most recent changes with links to updates.</description>
    <language>en</language>
    <item>
      <title>{title}</title>
      <pubDate>{pub_date}</pubDate>
      <sparkle:releaseNotesLink>{v['RELEASE_URL']}</sparkle:releaseNotesLink>
      <sparkle:minimumSystemVersion>14.0</sparkle:minimumSystemVersion>
      <sparkle:version>{v['BUILD']}</sparkle:version>
      <sparkle:shortVersionString>{v['VERSION']}</sparkle:shortVersionString>
      <enclosure url="{v['DOWNLOAD_URL']}"
                 type="application/octet-stream"
                 sparkle:edSignature="{v['SIGNATURE']}"
                 length="{v['LENGTH']}" />
    </item>
  </channel>
</rss>
"""
with open(os.environ['APPCAST_PATH'], 'w', encoding='utf-8') as f:
    f.write(xml)
PY

xmllint --noout "$APPCAST_PATH"
echo "Built: $APPCAST_PATH"

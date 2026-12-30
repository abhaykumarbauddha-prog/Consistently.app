#!/usr/bin/env bash
set -euo pipefail

# Packages the macOS release build into a clean DMG and prints its SHA-256 hash.
# Usage: ./scripts/package_macos_dmg.sh [version]
# Example: ./scripts/package_macos_dmg.sh 1.0.0

VERSION="${1:-1.0.0}"
REPO_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
APP_DIR="$REPO_ROOT/app"
APP_BUNDLE="$APP_DIR/build/macos/Build/Products/Release/consistently.app"
OUT_DIR="$APP_DIR/build/release"
STAGE_DIR="$OUT_DIR/dmg_stage"
DMG_PATH="$OUT_DIR/consistently-v${VERSION}-macos.dmg"

if [[ ! -d "$APP_BUNDLE" ]]; then
  echo "Release bundle not found. Building macOS release first..."
  (cd "$APP_DIR" && flutter build macos --release)
fi

rm -rf "$STAGE_DIR" "$DMG_PATH"
mkdir -p "$STAGE_DIR"
cp -R "$APP_BUNDLE" "$STAGE_DIR/"
ln -s /Applications "$STAGE_DIR/Applications"

hdiutil create \
  -volname "Consistently v${VERSION}" \
  -srcfolder "$STAGE_DIR" \
  -ov \
  -format UDZO \
  "$DMG_PATH"

rm -rf "$STAGE_DIR"

echo ""
echo "Created: $DMG_PATH"
shasum -a 256 "$DMG_PATH"
ls -lh "$DMG_PATH"

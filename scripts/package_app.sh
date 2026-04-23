#!/bin/zsh

set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
APP_NAME="Paster.app"
PRODUCT_NAME="PasterApp"
BUILD_DIR="$ROOT_DIR/.build/debug"
DIST_DIR="$ROOT_DIR/dist"
APP_DIR="$DIST_DIR/$APP_NAME"
CONTENTS_DIR="$APP_DIR/Contents"
MACOS_DIR="$CONTENTS_DIR/MacOS"
RESOURCES_DIR="$CONTENTS_DIR/Resources"
SOURCE_BINARY="$BUILD_DIR/$PRODUCT_NAME"
SOURCE_PLIST="$ROOT_DIR/Resources/Info.plist"

echo "Building $PRODUCT_NAME..."
swift build --package-path "$ROOT_DIR"

if [[ ! -f "$SOURCE_BINARY" ]]; then
  echo "Expected binary not found at $SOURCE_BINARY" >&2
  exit 1
fi

rm -rf "$APP_DIR"
mkdir -p "$MACOS_DIR" "$RESOURCES_DIR"

cp "$SOURCE_BINARY" "$MACOS_DIR/$PRODUCT_NAME"
cp "$SOURCE_PLIST" "$CONTENTS_DIR/Info.plist"

chmod +x "$MACOS_DIR/$PRODUCT_NAME"

echo "Packaged app bundle at:"
echo "$APP_DIR"

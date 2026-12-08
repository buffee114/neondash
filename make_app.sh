#!/bin/bash
set -euo pipefail

cd "$(dirname "$0")/.."

echo "==> swift build -c release"
swift build -c release

BIN_DIR="$(swift build -c release --show-bin-path)"
APP="build/NeonDash.app"

rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS"
mkdir -p "$APP/Contents/Resources"

cp "$BIN_DIR/NeonDash" "$APP/Contents/MacOS/NeonDash"
cp Resources/Info.plist "$APP/Contents/Info.plist"
chmod +x "$APP/Contents/MacOS/NeonDash"

# ad-hoc signature so macOS is happier launching it
codesign --force --deep --sign - "$APP" 2>/dev/null || true

echo "==> built $APP"

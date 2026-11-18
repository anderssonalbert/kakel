#!/bin/bash
# Build Kakel in release mode, assemble build/Kakel.app and sign it.
# Usage: SIGN_IDENTITY=<SHA-1 fingerprint> scripts/bundle.sh
set -euo pipefail

cd "$(dirname "$0")/.."

: "${SIGN_IDENTITY:?Set SIGN_IDENTITY (see Makefile)}"

APP="build/Kakel.app"

# SWIFT_FLAGS is optional (see Makefile). Left unquoted so it can hold several flags.
# shellcheck disable=SC2086
swift build -c release --product KakelApp ${SWIFT_FLAGS:-}
# shellcheck disable=SC2086
BIN_DIR="$(swift build -c release --show-bin-path ${SWIFT_FLAGS:-})"

rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN_DIR/KakelApp" "$APP/Contents/MacOS/Kakel"
cp Resources/Info.plist "$APP/Contents/Info.plist"
cp Resources/AppIcon.icns "$APP/Contents/Resources/AppIcon.icns"

# No KeyboardShortcuts resource bundle (DECISIONS D20): Kakel never calls the
# code that reads it. verify.sh check 7 enforces that.

# No entitlements (DECISIONS D18). Hardened runtime on.
codesign --force --options runtime --timestamp=none \
    --sign "$SIGN_IDENTITY" \
    "$APP"

codesign --verify --strict --verbose=2 "$APP"

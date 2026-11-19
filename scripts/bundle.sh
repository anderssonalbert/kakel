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

# App icon: The author's Icon Composer file. actool writes Assets.car (the Liquid Glass
# icon macOS 26 shows) and AppIcon.icns (a flat fallback) into the app. Needs Xcode.
# actool can exit 0 after an error, so bundle.sh also looks for error lines and the files.
ACTOOL_OUT="$(xcrun actool Resources/AppIcon.icon --compile "$APP/Contents/Resources" \
    --platform macosx --minimum-deployment-target 26.0 --app-icon AppIcon \
    --output-partial-info-plist build/AppIcon-partial.plist \
    --output-format human-readable-text)"
if grep -qiE 'error|warning' <<<"$ACTOOL_OUT"; then
    echo "$ACTOOL_OUT" >&2
fi
if grep -qi 'error' <<<"$ACTOOL_OUT" \
    || [[ ! -f "$APP/Contents/Resources/Assets.car" || ! -f "$APP/Contents/Resources/AppIcon.icns" ]]; then
    echo "bundle: actool did not compile the app icon" >&2
    exit 1
fi
# Info.plist names the icon by hand. Stop when actool names it differently.
for KEY in CFBundleIconName CFBundleIconFile; do
    WANT="$(plutil -extract "$KEY" raw build/AppIcon-partial.plist 2>/dev/null || true)"
    HAVE="$(plutil -extract "$KEY" raw Resources/Info.plist 2>/dev/null || true)"
    if [[ "$WANT" != "$HAVE" ]]; then
        echo "bundle: $KEY is '$HAVE' in Info.plist, but actool wrote '$WANT'" >&2
        exit 1
    fi
done

# No KeyboardShortcuts resource bundle (DECISIONS D20): Kakel never calls the
# code that reads it. verify.sh check 7 enforces that.

# No entitlements (DECISIONS D18). Hardened runtime on.
codesign --force --options runtime --timestamp=none \
    --sign "$SIGN_IDENTITY" \
    "$APP"

codesign --verify --strict --verbose=2 "$APP"

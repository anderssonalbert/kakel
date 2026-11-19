#!/bin/bash
# Security checks for Kakel (DECISIONS section 5). Exits non-zero if any check fails.
# Usage: BUNDLE_ID=local.boalbert.kakel scripts/verify.sh
# This script does not build. Run `make app` first.
set -uo pipefail

cd "$(dirname "$0")/.."

: "${BUNDLE_ID:?Set BUNDLE_ID (see Makefile)}"

APP="build/Kakel.app"
BINARY="$APP/Contents/MacOS/Kakel"
FAILED=0

pass() { echo "PASS  $1"; }
fail() { echo "FAIL  $1"; FAILED=1; }

# 1. One dependency: KeyboardShortcuts, exact 3.1.0.
PACKAGES=$(grep -c '\.package(' Package.swift)
if [[ "$PACKAGES" -ne 1 ]]; then
    fail "Package.swift declares $PACKAGES packages, expected 1"
elif ! grep -qE '\.package\(url: "https://github.com/sindresorhus/KeyboardShortcuts(\.git)?", exact: "3\.1\.0"\)' Package.swift; then
    fail "the package is not KeyboardShortcuts with exact: \"3.1.0\""
else
    pass "one package: KeyboardShortcuts, exact 3.1.0"
fi

if [[ ! -f Package.resolved ]]; then
    fail "Package.resolved is missing"
else
    PINS=$(plutil -extract pins raw Package.resolved 2>/dev/null)
    PIN_ID=$(plutil -extract pins.0.identity raw Package.resolved 2>/dev/null)
    PIN_VERSION=$(plutil -extract pins.0.state.version raw Package.resolved 2>/dev/null)
    if [[ "$PINS" == "1" && "$PIN_ID" == "keyboardshortcuts" && "$PIN_VERSION" == "3.1.0" ]]; then
        pass "Package.resolved lists only keyboardshortcuts 3.1.0"
    else
        fail "Package.resolved: $PINS pins, first is '$PIN_ID' '$PIN_VERSION'"
    fi
fi

# 2. No forbidden API in Sources. `\.post\(tap:` catches the instance call
# `event.post(tap:)`. `CGS[A-Z]` and `SLS[A-Z]` catch every private CGS or SLS call.
FORBIDDEN='URLSession|URLRequest|NWConnection|import Network|socket\(|_AXUIElementGetWindow|CGS[A-Z]|SLS[A-Z]|dlopen|dlsym|CGEvent\.tapCreate|CGEventTap|CGEvent\.post|CGEventPost|\.post\(tap:|postToPid|addGlobalMonitorForEvents|NSAppleScript|NSUserNotification|UNUserNotificationCenter|AppIntent|NSXPCConnection|onOpenURL|print\(|NSLog\('
if HITS=$(grep -rnE "$FORBIDDEN" Sources); then
    fail "forbidden API in Sources:"
    echo "$HITS" | sed 's/^/      /'
else
    pass "no forbidden APIs in Sources"
fi

# 2b. KakelCore stays pure: no AppKit, Cocoa, SwiftUI or Carbon (CLAUDE.md, Layout).
# Also catches attributes (`@preconcurrency import`) and kinds (`import class AppKit.NSScreen`).
UI_IMPORT='^[[:space:]]*(@[[:alnum:]_]+[[:space:]]+)*import[[:space:]]+([[:alpha:]]+[[:space:]]+)?(AppKit|Cocoa|SwiftUI|Carbon)([^[:alnum:]_]|$)'
if HITS=$(grep -rnE "$UI_IMPORT" Sources/KakelCore); then
    fail "KakelCore imports a UI framework:"
    echo "$HITS" | sed 's/^/      /'
else
    pass "KakelCore has no AppKit, Cocoa, SwiftUI or Carbon import"
fi

# 3. No log call interpolates a window title.
TITLE_LEAK='(log|logger|Logger)[^"]*\.(trace|debug|info|notice|log|warning|error|critical|fault)\(.*\\\([^)]*([Tt]itle|kAXTitle)'
if HITS=$(grep -rnE "$TITLE_LEAK" Sources); then
    fail "a log call may log a window title:"
    echo "$HITS" | sed 's/^/      /'
else
    pass "no log call interpolates a title"
fi

# 4. Info.plist of the built app: bundle ID, agent app, no URL types or Services.
PLIST="$APP/Contents/Info.plist"
PLIST_ID=$(plutil -extract CFBundleIdentifier raw "$PLIST")
if [[ "$PLIST_ID" == "$BUNDLE_ID" ]]; then
    pass "Info.plist bundle ID is $BUNDLE_ID"
else
    fail "Info.plist bundle ID '$PLIST_ID' differs from BUNDLE_ID '$BUNDLE_ID'"
fi

if [[ "$(plutil -extract LSUIElement raw "$PLIST" 2>/dev/null)" == "true" ]]; then
    pass "Info.plist has LSUIElement = true"
else
    fail "Info.plist lacks LSUIElement = true"
fi

if plutil -extract CFBundleURLTypes raw "$PLIST" >/dev/null 2>&1 \
    || plutil -extract NSServices raw "$PLIST" >/dev/null 2>&1; then
    fail "Info.plist declares URL types or Services"
else
    pass "Info.plist declares no URL types or Services"
fi

# Checks below need the built, signed app.
if [[ ! -d "$APP" || ! -f "$BINARY" ]]; then
    fail "$APP or its binary not found (run make app first)"
    echo "verify: FAILED"
    exit 1
fi
if ! codesign --verify "$APP" 2>/dev/null; then
    fail "$APP has no valid signature"
    echo "verify: FAILED"
    exit 1
fi

# 5. Signature: no entitlements, hardened runtime, Team ID, DR without cdhash.
ENTITLEMENTS=$(codesign -d --entitlements - --xml "$APP" 2>/dev/null)
if [[ -z "$ENTITLEMENTS" ]]; then
    pass "entitlements are empty"
else
    fail "the app has entitlements: $ENTITLEMENTS"
fi

SIG_INFO=$(codesign -dv "$APP" 2>&1)
if grep -qE 'flags=0x[0-9a-f]+\([^)]*runtime' <<<"$SIG_INFO"; then
    pass "hardened runtime is on"
else
    fail "hardened runtime flag missing"
fi

TEAM=$(sed -n 's/^TeamIdentifier=//p' <<<"$SIG_INFO")
if [[ -n "$TEAM" && "$TEAM" != "not set" ]]; then
    pass "TeamIdentifier is set"
else
    fail "TeamIdentifier is not set (ad-hoc signature? check local.mk)"
fi

DR=$(codesign -d -r- "$APP" 2>&1)
if grep -q 'anchor apple generic' <<<"$DR"; then
    pass "designated requirement has 'anchor apple generic'"
else
    fail "designated requirement lacks 'anchor apple generic'"
fi
if grep -q 'cdhash' <<<"$DR"; then
    fail "designated requirement contains cdhash"
else
    pass "designated requirement has no cdhash"
fi

# 6. Linked libraries: system only.
BAD_LIBS=$(otool -L "$BINARY" | tail -n +2 | awk '{print $1}' \
    | grep -vE '^(/System/Library/|/usr/lib/)')
if [[ -z "$BAD_LIBS" ]]; then
    pass "linked libraries are system only"
else
    fail "non-system libraries linked: $BAD_LIBS"
fi

# 7. No KeyboardShortcuts code that reads its resource bundle (DECISIONS D20).
# The app ships without the bundle, so these calls would crash Kakel.
BUNDLE_USERS='RecorderCocoa|KeyboardShortcuts\.Recorder|\bRecorder\(|shortcutValidation|\.description\b'
if HITS=$(grep -rnE "$BUNDLE_USERS" Sources); then
    fail "Sources use KeyboardShortcuts' recorder or Shortcut.description:"
    echo "$HITS" | sed 's/^/      /'
else
    pass "no KeyboardShortcuts recorder or Shortcut.description in Sources"
fi

# 8. The app icon (compiled from Resources/AppIcon.icon) is inside the app. The built
# Info.plist names it as actool did, and Assets.car holds an icon of that name.
ICON_NAME="$(plutil -extract CFBundleIconName raw "$PLIST" 2>/dev/null)"
if [[ -f "$APP/Contents/Resources/Assets.car" && -f "$APP/Contents/Resources/AppIcon.icns" ]] \
    && [[ "$ICON_NAME" == "AppIcon" ]] \
    && [[ "$(plutil -extract CFBundleIconFile raw "$PLIST" 2>/dev/null)" == "AppIcon" ]] \
    && [[ "$(plutil -extract CFBundleIconName raw build/AppIcon-partial.plist 2>/dev/null)" == "$ICON_NAME" ]] \
    && xcrun assetutil --info "$APP/Contents/Resources/Assets.car" 2>/dev/null \
        | grep -q "\"Name\" : \"$ICON_NAME\""; then
    pass "app icon is inside the app"
else
    fail "app icon missing (Assets.car with icon AppIcon and AppIcon.icns in Contents/Resources; CFBundleIconName and CFBundleIconFile = AppIcon in the built and actool Info.plist)"
fi

# 9. Strict signature check.

if codesign --verify --strict "$APP" 2>/dev/null; then
    pass "codesign --verify --strict passes"
else
    fail "codesign --verify --strict fails"
fi

if [[ $FAILED -ne 0 ]]; then
    echo "verify: FAILED"
    exit 1
fi
echo "verify: all checks passed"

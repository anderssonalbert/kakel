# Signing identity: set it in local.mk (git-ignored), for example
#   SIGN_IDENTITY = <SHA-1 fingerprint from: security find-identity -v -p codesigning>
# Without local.mk, Kakel is signed ad-hoc ("-"): it runs, but it loses the
# Accessibility permission after every rebuild.
-include local.mk
SIGN_IDENTITY ?= -
BUNDLE_ID ?= local.boalbert.kakel

# Extra flags for swift build/test. Inside another sandbox (for example the
# agent's nono sandbox) use SWIFT_FLAGS=--disable-sandbox. This only turns off
# SwiftPM's build-time sandbox. It does not change the app's sandbox.
SWIFT_FLAGS ?=

APP := build/Kakel.app
INSTALL_DIR := $(HOME)/Applications
LOG_DIR := $(HOME)/Library/Logs/Kakel

export SIGN_IDENTITY BUNDLE_ID SWIFT_FLAGS

.PHONY: build test app run install verify logs icon reset-tcc sessions

build:
	swift build $(SWIFT_FLAGS)

test:
	swift test $(SWIFT_FLAGS)

app:
	scripts/bundle.sh

run:
	open $(APP)

# pkill sends SIGTERM, which ends Kakel at once (applicationWillTerminate
# does not run; Kakel saves nothing on quit). Wait up to 5 seconds for it to
# exit. Stop if it still runs, so open does not just reactivate the old build.
install: app
	-pkill -x Kakel
	@for i in $$(seq 1 50); do pgrep -x Kakel >/dev/null || exit 0; sleep 0.1; done; \
		echo "Kakel is still running. Quit it, then run make install again." >&2; exit 1
	mkdir -p $(INSTALL_DIR)
	rm -rf $(INSTALL_DIR)/Kakel.app
	ditto $(APP) $(INSTALL_DIR)/Kakel.app
	open $(INSTALL_DIR)/Kakel.app

verify:
	scripts/verify.sh

# Draws the app icon (scripts/make-icon.swift) and packs Resources/AppIcon.icns.
# Run it after changing the drawing; commit the .icns.
ICONSET := build/AppIcon.iconset
icon:
	mkdir -p $(ICONSET)
	swift scripts/make-icon.swift build/AppIcon-1024.png
	@for size in 16 32 128 256 512; do \
		sips -z $$size $$size build/AppIcon-1024.png --out $(ICONSET)/icon_$${size}x$${size}.png >/dev/null; \
		double=$$((size * 2)); \
		sips -z $$double $$double build/AppIcon-1024.png --out $(ICONSET)/icon_$${size}x$${size}@2x.png >/dev/null; \
	done
	iconutil -c icns $(ICONSET) -o Resources/AppIcon.icns

# Kakel's own log (DECISIONS D25). The agent reads this, not the system log.
logs:
	tail -n 200 $(LOG_DIR)/kakel.log

# Removes Kakel's Accessibility permission. Ask the user first: only the user can grant it again.
reset-tcc:
	tccutil reset Accessibility $(BUNDLE_ID)

# Export Claude Code sessions for this repo to docs/sessions/ (one Markdown file each).
sessions:
	python3 scripts/export-sessions.py

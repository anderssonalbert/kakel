# Kakel: personal macOS window manager

Kakel moves and resizes the front window with keyboard shortcuts, like Rectangle. It is for the author's own Mac only. It is not distributed.

Read `docs/DECISIONS.md` and `docs/PLAN.md` before you start. Work one phase at a time. Follow the acceptance criteria in `docs/PLAN.md`. Read "Current status" in `docs/FINDINGS.md` when you resume work.

- App name: `Kakel`
- Bundle ID: `local.boalbert.kakel`
- Target: macOS 26.0. Swift 6 language mode. Swift Testing for tests.

## Hard rules (simplicity first)

- **One dependency only:** `KeyboardShortcuts`, pinned with `exact: "3.1.0"`. Commit `Package.resolved`. Never add another package.
- **Never use KeyboardShortcuts' recorder** (`Recorder`, `RecorderCocoa`, `.shortcutValidation`) **or `Shortcut.description`** (also `"\(shortcut)"`). They read a resource bundle that Kakel does not ship, and Kakel would crash (DECISIONS D20). Use Kakel's own `ShortcutRecorder`.
- **No App Sandbox and no entitlements.** The Accessibility API does not work in the sandbox (DECISIONS D18). The signed app must have an empty entitlement set. Hardened runtime stays on.
- **Public Accessibility API only.** Never use private APIs: `_AXUIElementGetWindow`, `CGS*`, `SLS*`, `dlopen`, `dlsym`.
- **No input injection or input monitoring.** Never use `CGEventTap`, `CGEvent.post`, `CGEventPost` or `NSEvent.addGlobalMonitorForEvents`. Kakel only needs the Accessibility permission.
- **No network code.** Never use `URLSession`, `URLRequest`, `NWConnection`, sockets or `import Network`.
- **Logging:** `os.Logger`, mirrored to `~/Library/Logs/Kakel/kakel.log` (DECISIONS D25). No `print` or `NSLog`. Never log window titles or other content from other apps. Log the action, the app's bundle ID, frames and errors. Mark these values `privacy: .public`.
- **No URL schemes, App Intents, notifications, AppleScript, Services or XPC.**
- **Out of scope:** drag-to-snap, Todo mode, Stage Manager handling, animation, auto-update, localization, Rectangle Pro features.

If a task seems to need a dependency, an entitlement, a private API, network access, or a change to these rules: **stop and ask the user.**

## Layout

- `Sources/KakelCore`: pure logic (actions, layout math, gaps, coordinates, screens, display transfer, restore history, shortcut rules). No AppKit. `Sendable` value types.
- `Sources/KakelApp`: AppKit and SwiftUI app (status item, Accessibility, executor, hotkeys, settings). Default `MainActor` isolation.
- `Tests/KakelCoreTests`: unit tests for everything in `KakelCore`.
- `Resources`: `Info.plist`, `AppIcon.icns` (made by `make icon`).
- `scripts`: `bundle.sh`, `verify.sh`, `make-icon.swift`, `export-sessions.py`.
- `docs`: `DECISIONS.md`, `PLAN.md`, `FINDINGS.md`.
- `reference/` (git-ignored, read only):
  - `reference/rectangle`: Rectangle at commit `8ab33d0`.
  - `reference/clip`: The author's Clip app. Reuse its build scripts and settings window (DECISIONS section 7).

## Commands

- `make test`: `swift test`
- `make app`: release build, assemble `build/Kakel.app`, sign with the Apple Development identity
- `make run`: open `build/Kakel.app`
- `make install`: quit Kakel, copy to `~/Applications/Kakel.app`, open it
- `make verify`: signature, entitlements, dependencies, forbidden APIs, logging rule, linked libraries, no KeyboardShortcuts recorder, app icon
- `make logs`: `tail -n 200 ~/Library/Logs/Kakel/kakel.log`
- `make icon`: draw the app icon (`scripts/make-icon.swift`) and pack `Resources/AppIcon.icns`. Commit the `.icns`.
- `make reset-tcc`: `tccutil reset Accessibility local.boalbert.kakel`. **Ask the user first.** It removes the permission, and only the user can grant it again.
- `make sessions`: export Claude Code sessions to `docs/sessions/`

Inside the nono sandbox, use `SWIFT_FLAGS=--disable-sandbox` (for example `make test SWIFT_FLAGS=--disable-sandbox`). This only turns off SwiftPM's build-time sandbox.

The signing identity (SHA-1 fingerprint) is in `local.mk`, which git ignores. Without `local.mk`, builds are signed ad-hoc and lose the Accessibility permission after every rebuild. Never commit `local.mk`.

## What the agent may run

The user sets up the nono sandbox (PLAN Phase A). Every grant is limited to Kakel. The agent may:
- build, test and sign: `make test`, `make app`, `make verify`.
- read **only** `~/Library/Logs/Kakel/`: Kakel's log file. For a visual check of Kakel's windows, ask the user for a screenshot.

The agent cannot launch apps. nono cannot limit `open` to Kakel, so the sandbox has no `open` grant (R19, `docs/FINDINGS.md`). The user runs `make run` and `make install`. Ask the user and wait.

The agent may not run `log show`, `log stream` or `screencapture`. Do not run them even as a negative test: `screencapture` makes macOS ask the user for Screen Recording. These read the whole system log or the whole screen. The agent may not grant permissions, change System Settings, or press hotkeys. The user presses the hotkeys. The agent then reads `make logs` and checks "calculated" against "resulting" frames.

## Conventions

- Small files. One main type per file.
- Put logic in `KakelCore` with tests **before** the app code that uses it.
- Write acceptance tests as user outcomes ("Restore puts the window back where it was"), not as code facts ("restore() reads the store").
- Run `make test` and `make verify` before each commit. Commit at the end of each phase, and after each fix.
- After each phase, run `/code-review high`. `/ultrareview` is optional, once the whole project is done (the author's choice).
- Write manual test results, surprises and open questions in `docs/FINDINGS.md` right away.
- Manual steps marked **(manual)** in the plan need the user. Ask the user and wait.
- When something is unclear or conflicts with the docs: stop and ask.

## Writing rules (docs, README, comments)

- Plain English. One idea per sentence. Short sentences. Active voice.
- One term per concept. No filler words.
- The README follows the layout of `reference/clip/README.md`.

## Reference: Rectangle

Rectangle (MIT, https://github.com/rxhanson/Rectangle, commit `8ab33d0`) is a reference. The useful files are listed in `docs/DECISIONS.md`, section 1. Read the file before you port it. Do not port from memory.

When you port Rectangle code, add a header comment to the file and add Rectangle's MIT notice to `NOTICE.md`.

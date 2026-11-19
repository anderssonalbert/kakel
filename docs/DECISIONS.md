# Kakel: technical decisions

Kakel is a personal, native macOS window manager. It copies the keyboard-shortcut core of Rectangle. It is for one user on one Mac and is not distributed.

- Target: macOS Tahoe 26.6.2. Swift 6.3, Xcode 26 toolchain (no Xcode project).
- Scope IN: window actions from global shortcuts, a menu bar menu, a settings window.
- Scope OUT: drag-to-snap, Todo mode, Stage Manager handling, animation, auto-update, localization, URL scheme.

Labels:
- **(verified in code)**: confirmed in Rectangle, Clip or KeyboardShortcuts source at the pinned commit.
- **(verified in Clip)**: confirmed by running Clip on this Mac (see Clip's `docs/FINDINGS.md`).
- **(external source)**: from documentation or reports, not checked in code.
- **(to test)**: only a run on this Mac can confirm it. The plan says when.

## 0. References

| Reference | Location for the agent | Pinned at |
|---|---|---|
| Rectangle (MIT) | `reference/rectangle` (git-ignored) | commit `8ab33d080b608f5196deaf5d1c34a5500f7aa0ce` (2026-11-16) |
| Clip (the author's app) | `reference/clip` (git-ignored, local clone) | Clip's HEAD on the day of Phase A. Note the commit in `FINDINGS.md`. |
| KeyboardShortcuts (MIT) | SwiftPM checkout | tag `3.1.0` (2026-09-12) |

Rectangle paths below are relative to `reference/rectangle/Rectangle/`. Clip paths are relative to `reference/clip/`.

## 1. Rectangle reference map (verified in code)

| Concern | Rectangle file | What it does | Kakel takes |
|---|---|---|---|
| App wiring | `AppDelegate.swift` | Checks AX trust. Creates `WindowManager`, `ShortcutManager` and the other managers only after trust (`accessibilityTrusted()`). | The startup order only. |
| AX wrapper | `General/AccessibilityElement.swift` | Wraps `AXUIElement`. Reads and writes position and size. Finds the front window. Handles `AXEnhancedUserInterface`. | A reduced port (about 150 lines). |
| AX helpers | `Utilities/AXExtension.swift` | `getValue`, `setValue`, `AXValue` conversion, `isValueSettable`. | Port, without `getWindowId`. |
| Coordinates | `Utilities/CGExtension.swift` | `screenFlipped`, and a pure variant `screenFlipped(primaryScreenMaxY:)`. | Port the pure variant exactly. |
| Executor | `Managers/WindowManager.swift` | Plans a move, calculates, adjusts for gaps, applies, records history. | A simplified port. |
| Frame write | `WindowMover/*.swift` | A chain: `StandardWindowMover` → `EdgeAlignmentWindowMover` → `BestEffortWindowMover`. Fixed-size windows: `FixedSizeWindowMover` → `BestEffortWindowMover`. | `BestEffortWindowMover` logic only (clamp to screen). |
| Actions | `WindowAction/WindowAction.swift` | Enum of all actions. `alternateDefault` (about line 729) is the "Recommended" shortcut set. `gapSharedEdge`, `gapsApplicable`, `resizes`. | 19 actions and their defaults. |
| Math | `WindowCalculation/*.swift` | One class per action. Plain `CGRect` arithmetic. | Pure functions in `KakelCore`. |
| Display move | `WindowCalculation/DisplayTransfer.swift`, `NextPrevDisplayCalculation.swift` | Edge-aware transfer to another display. Pure CoreGraphics. Tests in `../RectangleTests/DisplayTransferTests.swift`. | Port the file and its tests. |
| Gaps | `WindowCalculation/GapCalculation.swift` | `applyGaps`: full gap on screen edges, half gap on shared edges. | Port exactly. |
| Screens | `General/ScreenDetection.swift` | Current screen = screen that contains the window, else the largest overlap. Ordering for next and previous. | `screenContaining` and one ordering rule. |
| History | `WindowAction/WindowHistory.swift`, `Managers/WindowManager.swift` (`reconcileHistory`, `restore`) | Restore rects keyed by `CGWindowID`. | Same logic, generic key, in `KakelCore`. |
| Hotkeys | `Managers/ShortcutManager.swift` | Binds actions with MASShortcut. | Not used. KeyboardShortcuts instead. |
| Login item | `General/LaunchOnLogin.swift` | `SMAppService.mainApp`. | Not used. Clip's copy instead. |
| Permission UI | `AccessibilityAuthorization/AccessibilityAuthorization.swift`, `AccessibilityView.swift` | Shows a window, polls `AXIsProcessTrusted()` every 0.3 s, opens the System Settings pane. | The polling and the deep link. |
| Menu bar | `General/RectangleStatusItem.swift`, `AppDelegate.swift` (`menuWillOpen`) | `NSStatusItem` + `NSMenu`. Menu actions run on the frontmost app's window. | The idea. Clip's status item code. |

Rectangle's keyboard path: hotkey → `ShortcutManager.execute` → `WindowManager.execute` → `AccessibilityElement.getFrontWindowElement()` → `ScreenSelector` / `ScreenDetection` → `WindowCalculationFactory.calculationsByAction[action].calculate` → `GapTargetAdjuster` → window mover chain → `WindowHistory.recordAction`.

## 2. Decisions

| # | Topic | Decision | Reason |
|---|---|---|---|
| D1 | Language, UI | Swift 6. AppKit for the app shell (status item, menu, settings window). SwiftUI for the settings pages inside the window. | Same split as Clip (verified in Clip). |
| D2 | App type | Agent app (`LSUIElement = true`). `main.swift` + `AppDelegate` + `NSStatusItem` with an `NSMenu`. Left click opens the menu. | Clip's structure (verified in Clip). Rectangle also uses `NSStatusItem` + `NSMenu` and runs menu actions on the frontmost app (verified in code). A status item menu does not make Kakel the active app. This replaces the SwiftUI `MenuBarExtra` from the earlier plan. |
| D3 | Hotkeys | `KeyboardShortcuts`, `exact: "3.1.0"`. The author's choice. | Carbon `RegisterEventHotKey` inside, no extra permission. Kakel uses UserDefaults storage, `onKeyDown`, `getShortcut`/`setShortcut(_:for:)`, `reset`, `isEnabled`, `Shortcut.isTakenBySystem` and `NSMenuItem.setShortcut(for:)` (verified in code). Kakel does **not** use KeyboardShortcuts' recorder (`Recorder`, `RecorderCocoa`, `.shortcutValidation`) or `Shortcut.description`: they read the package's resource bundle, which a signed app cannot hold (D20, R17). Clip's own `HotKey.swift` is not reused: it registers every hotkey with ID 1 and its handler does not check the ID, so it supports one shortcut only (verified in code). |
| D4 | Window access | Public AX API: `kAXFocusedWindowAttribute`, `kAXWindowsAttribute`, `kAXPositionAttribute`, `kAXSizeAttribute`. | Same as Rectangle. |
| D5 | Front window | Frontmost app → focused window → first item in `kAXWindows` → system-wide focused element's window. Stop there. | Rectangle has one more fallback with `CGWindowListCopyWindowInfo` and the private `_AXUIElementGetWindow` (verified in code). The hard rules forbid it. |
| D6 | Frame write | Size → position → size. Read the frame back. If the window is outside `visibleFrame`, move it inside (clamp). On a move to another display, if the size is wrong, write again at once, then once more after 25 ms. | Rectangle's `setFrame`, `BestEffortWindowMover` and cross-display retry (`WindowManager.crossDisplayRetries`) (verified in code). Rectangle's newer `setImmediateFrame` heuristics are skipped. |
| D7 | Enhanced UI | Before a move: read `AXEnhancedUserInterface` on the app element. If `true`, set it to `false`. After the move: set it back, except for the Chromium browsers in Rectangle's list. | Rectangle's default mode `.automatic` (`Config/Defaults.swift`, `EnhancedUI` in `AccessibilityElement.swift`) (verified in code). |
| D8 | Coordinates | Calculate in Cocoa space (`NSScreen.visibleFrame`, origin bottom-left, y up). Convert once at the AX boundary: `y_ax = primaryMaxY − rect.maxY`, with `primaryMaxY = NSScreen.screens[0].frame.maxY`. | `CGRect.screenFlipped(primaryScreenMaxY:)` (verified in code). Use `screens[0]`, never `NSScreen.main`. |
| D9 | Current screen | If a screen's `frame` contains the window, use it. Else the screen with the largest share of the window. Else the first screen. | `ScreenDetection.screenContaining` (verified in code). |
| D10 | Display order | Sort by `frame.minX`, then by `frame.maxY` (top first). Wrap around. | Rectangle offers this as `ScreenOrdering.minX`. Its default `.yThenMinX` (horizontal bands, top first) is more complex (verified in code). |
| D11 | Next/previous display | Port `DisplayTransfer.transferredRect` with `edgeTolerance = 4 + gapSize`. | Rectangle's default (verified in code). Edges that touch the source screen stay against the target's edges. Other windows keep size and relative center. |
| D12 | Gaps | One setting `gapSize` (default 0). Apply to halves, corners, thirds, two-thirds and Maximize. Not to Almost Maximize, Center, Restore or display moves. | `WindowAction.gapsApplicable` and `gapSharedEdge` with Rectangle's defaults (verified in code). |
| D13 | Restore | Pure `WindowHistory<Key: Hashable>` in `KakelCore` (named `RestoreHistory` until Phase 7). The app uses `AXUIElement` as the key. Save the current frame before an action when there is no entry, or when the window moved since Kakel last placed it. Restore writes size → position → size. | `WindowManager.reconcileHistory` and `restore` (verified in code). `AXUIElement` is Hashable through `CFHash`/`CFEqual`. Rectangle uses `CFHash` as its fallback window ID (verified in code). History is lost on quit. That is acceptable. |
| D14 | Repeat behavior | Cycling as in the author's Rectangle (mode "cycle sizes on side actions", sizes ½ ⅔ ⅓, corners expand horizontally). Halves: ½ → ⅔ → ⅓ → ½. Corners: the width cycles the same way at half height. First Third → Center Third → Last Third; Last Third the other way. First Two Thirds ↔ Last Two Thirds. A window moved since (more than 1 pt), or restored, starts over. Fixed-size windows do not cycle. `KakelCore.RepeatCycle` and `WindowHistory` (the last action and its press count per window). | The author's choice (Phase 7, 2026-11-18), before the day of use; it replaced the earlier "no cycling". Ported from Rectangle's `.resize` mode (`RepeatedExecutionsCalculation`, `CycleSize`, the thirds calculations) (verified in code). |
| D15 | Settings storage | KeyboardShortcuts stores shortcuts (keys `KeyboardShortcuts_<name>`). A small `Settings` struct over `UserDefaults` for `gapSize` and `almostMaximizeRatio`. | Same pattern as Clip's `SettingsStore` (verified in Clip). |
| D16 | Launch at login | Copy Clip's `Sources/ClipApp/Settings/LaunchAtLogin.swift` (`SMAppService.mainApp`). Read `.status` each time. | Same API as Rectangle (verified in code). Works in Clip (to test from `~/Applications`, see R14). |
| D17 | Settings window | Reuse Clip's System Settings-style window: `SettingsWindowController`, `SettingsComponents`, the pane enum pattern of `SettingsView`. Pages: General, Shortcuts, Layout, About. Open it with `NSApp.activate()`, `makeKeyAndOrderFront`, `orderFrontRegardless`. | The author's choice. The look is done and tested. Clip solved "window opens behind other apps" with these three calls (verified in Clip). |
| D18 | Sandbox, signing | No App Sandbox. No entitlements. Hardened runtime on. Sign with the Apple Development certificate from the free Personal Team, by SHA-1 fingerprint in `local.mk`. Never ad-hoc for real use. | AX does not work in the sandbox (Apple DTS, external source). Rectangle ships with empty entitlement files (verified in code). With this certificate, Clip kept its Accessibility-list permission across rebuilds; ad-hoc builds lost it (verified in Clip, 2026-11-18). |
| D19 | Build | Swift package + `Makefile` + `scripts/bundle.sh`, copied from Clip. No Xcode project. Targets: `KakelCore` (library), `KakelApp` (executable, `.defaultIsolation(MainActor.self)`), `KakelCoreTests` (Swift Testing). | Proven in Clip (verified in Clip). No `project.pbxproj` edits, no Xcode GUI steps. |
| D20 | Resource bundle | Kakel ships without `KeyboardShortcuts_KeyboardShortcuts.bundle` and never calls code that reads it: the recorder and `Shortcut.description` (also `"\(shortcut)"`). Kakel has its own recorder, adapted from Clip's `Settings/ShortcutRecorder.swift`, and formats shortcut text itself. `verify.sh` check 7 fails on the recorder and on `.description`. The author's choice, 2026-11-18. | The generated accessor looks only in the `.app` root and in an absolute `.build` path. codesign refuses any file in the `.app` root. The `.build` path works only on the build Mac until `swift package clean` (tested in Phase 0, R17). A missing bundle stops the app with `fatalError`. Only `RecorderCocoa` and `Shortcut.description` read it (verified in code). |
| D21 | Animation | None. | Out of scope. |
| D22 | Threading | All AX calls on the main actor. `AXUIElementSetMessagingTimeout(appElement, 1.0)`. | A hung app then blocks Kakel for at most about 1 s. Rectangle does not set a timeout on its keyboard path (verified in code). Extra safety for Kakel. |
| D23 | Shortcut rules | `KakelCore.ShortcutRules`: no duplicates across Kakel's actions; require ⌘ or ⌃, except F-keys; no reserved ⌘ shortcuts. Kakel's own recorder calls it before it saves a shortcut. | KeyboardShortcuts checks the system and the app menu, but not duplicates inside the app (verified in code). The key rules come from Clip's `HotKeyRules` (verified in Clip). `Shortcut.carbonKeyCode` and `carbonModifiers` are public, so the rule stays pure (verified in code). |
| D24 | Install path | `~/Applications/Kakel.app` (`make install`). | Same as Clip. Permissions follow the signature, not the path. |
| D25 | Logging | `os.Logger`, subsystem `local.boalbert.kakel`, values marked `privacy: .public`. The same lines also go to `~/Library/Logs/Kakel/kakel.log` (`FileLog`, about 30 lines: append, roll over to `kakel.1.log` at 1 MB). Log action, bundle ID, current, calculated and resulting frames, and trust state at launch. Never log window titles. | The file gives the agent Kakel's log and nothing else. `log show` reads the whole system log, and a predicate only filters its output. `os.Logger` stays for the user and Console.app. Window titles can hold document names and mail subjects. |
| D26 | Agent environment | The agent runs in the nono sandbox. Every grant is limited to Kakel: read access to `~/Library/Logs/Kakel/` only. No `open`: nono cannot limit it to Kakel (R19), so the user launches Kakel. No `log show`, `log stream` or `screencapture`. The user sets this up with the nono skill (Plan Phase A). | Clip's agent could not launch the app or read logs, so every check was manual (verified in Clip). Unrestricted `open`, `log show` or `screencapture` would let the agent open any app, read every app's log or see the whole screen. The user does not want that. |
| D27 | Window snapshots | Removed (Phase 4, the author's choice). The user sends a screenshot when a page needs a visual check. | Drawing the window in code (`cacheDisplay`) gave blank images: the glass sidebar never draws, and the SwiftUI page drew only sometimes (FINDINGS, Phase 4). Can come back if development needs it. |

## 3. Action set and math (verified in code)

All rects are in Cocoa coordinates. `V` = `visibleFrame` of the target screen. "Landscape" means `V.width > V.height`.

| Action | Default | Rect |
|---|---|---|
| Left Half | ⌃⌥↑ | `w = floor(V.width/2 + 0.0001)`, x = `V.minX` |
| Right Half | ⌃⌥↓ | same `w`, x = `V.maxX − w` |
| Top Half | none | `h = floor(V.height/2 + 0.0001)`, y = `V.maxY − h` |
| Bottom Half | none | same `h`, y = `V.minY` |
| Top Left / Top Right / Bottom Left / Bottom Right | ⌃⌥U / ⌃⌥I / ⌃⌥J / ⌃⌥K | half width × half height, at the matching corner |
| First Third | ⌃⌥← | landscape: `w = floor(V.width/3)` at left. Portrait: `h = floor(V.height/3)` at top |
| Center Third | ⌃⌥F | landscape: `x = V.minX + t`, `w = V.width − 2t`, `t = floor(V.width/3)`. Portrait: same on y |
| Last Third | ⌃⌥G | landscape: `w = floor(V.width/3)` at right. Portrait: at bottom |
| First Two Thirds | ⌃⌥E | landscape: `w = floor(V.width·2/3)` at left. Portrait: at top |
| Last Two Thirds | ⌃⌥→ | landscape: `w = floor(V.width·2/3)` at right. Portrait: at bottom |
| Maximize | ⌃⌥↩ | `V` |
| Almost Maximize | none | `round(V.width·0.9)` × `round(V.height·0.9)`, centered with `round` |
| Center | none | keep size, center with `round`. If one side is larger than `V`, fill that axis. If both are larger, return `V` |
| Restore | none | saved frame |
| Next Display / Previous Display | ⌃⌥⌘→ / ⌃⌥⌘← | `DisplayTransfer` (D11) |

- The defaults are the author's own Rectangle shortcuts (2026-11-18), not Rectangle's `alternateDefault`. The halves use ⌃⌥↑ and ⌃⌥↓, so ⌃⌥← and ⌃⌥→ are free for First Third and Last Two Thirds. Actions marked "none" start without a shortcut; the user can record one in Settings.
- Gap rule (D12): inset the rect by `gap` on all sides. On each edge in `gapSharedEdge`, give back `gap/2`. Shared edges: Left Half → right; Right Half → left; Top Half → bottom; Bottom Half → top; corners → the two inner edges; First Third → right; Center Third → left and right; Last Third → left; First Two Thirds → right; Last Two Thirds → left. Portrait: the same on top and bottom.

## 4. macOS API notes

**Permission**
- Check with `AXIsProcessTrusted()`. Prompt once with `AXIsProcessTrustedWithOptions([kAXTrustedCheckOptionPrompt.takeUnretainedValue(): true] as CFDictionary)`.
- Poll every 0.5 s until trusted. Then register the hotkeys.
- Deep link: `x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility` (verified in code: Rectangle's `AccessibilityView.swift`).

**Values**
- Create with `AXValueCreate(.cgPoint, &p)` and `AXValueCreate(.cgSize, &s)`.
- Read with `AXValueGetType` + `AXValueGetValue`. Check the type first, as `AXExtension.swift` does.

**Windows to skip or treat specially**
- Sheets (`AXRole == AXSheet`): skip. Rectangle rejects them (verified in code).
- Fixed-size windows: if `AXUIElementIsAttributeSettable(window, kAXSizeAttribute)` is `false`, set the position only, then clamp. Rectangle uses `FixedSizeWindowMover` here (verified in code).
- Full-screen windows: no check. Rectangle does not check on the keyboard path (verified in code).

**KeyboardShortcuts 3.1.0 (verified in code)**
- Names: `KeyboardShortcuts.Name("leftHalf", initial: .init(.leftArrow, modifiers: [.control, .option]))`. The `default:` label is deprecated. No dots in names.
- Handler: `KeyboardShortcuts.onKeyDown(for:)`.
- Menu: `NSMenuItem.setShortcut(for:)` shows the shortcut. A hotkey pressed while the menu is open fires after the menu closes. The package docs suggest `KeyboardShortcuts.disable` in `menuWillOpen` and `enable` in `menuDidClose`.
- Reset: `KeyboardShortcuts.resetAll()`.
- Swift tools 6.2. The Option-only hotkey block on macOS 15.0–15.1 affected only sandboxed apps. It does not affect Kakel.

## 5. Build, signing and verification

Copied from Clip and adapted:

- `Package.swift`: swift-tools 6.2, `.macOS(.v26)`, one dependency: `.package(url: "https://github.com/sindresorhus/KeyboardShortcuts", exact: "3.1.0")`.
- `Resources/Info.plist`: Clip's file with `Kakel` names, `CFBundleIdentifier = local.boalbert.kakel`, `LSMinimumSystemVersion = 26.0`, `LSUIElement = true`.
- No entitlements file. `bundle.sh` signs with `codesign --force --options runtime --timestamp=none --sign "$SIGN_IDENTITY"`.
- `bundle.sh` does not copy the KeyboardShortcuts resource bundle (D20).
- `local.mk` (git-ignored): `SIGN_IDENTITY = <SHA-1 fingerprint>`. Use the fingerprint, not the name. The name holds an email, and an expired certificate can have the same name (Clip retrospective).
- The certificate lasts about one year (Apple DTS, external source; Clip ADR-12). No provisioning profile is needed.

`scripts/verify.sh` checks (fail on any):
1. `Package.swift` has exactly one `.package(`, for KeyboardShortcuts with `exact: "3.1.0"`. `Package.resolved` exists and lists only `keyboardshortcuts`.
2. No forbidden API in `Sources`: `URLSession|URLRequest|NWConnection|import Network|_AXUIElementGetWindow|CGSGetWindow|CGSMainConnection|SLS[A-Z]|dlopen|dlsym|CGEvent.tapCreate|CGEventTapCreate|CGEvent.post|CGEventPost|addGlobalMonitorForEvents|NSAppleScript|NSUserNotification|UNUserNotificationCenter|AppIntent|NSXPCConnection|onOpenURL|print\(|NSLog\(`.
3. No Logger call interpolates `title` or `kAXTitle`.
4. `Info.plist`: bundle ID matches the `Makefile`; `LSUIElement` is true; no URL types or Services.
5. Signed app: entitlements are empty; hardened runtime flag set; `TeamIdentifier` set; DR has `anchor apple generic` and no `cdhash`.
6. Linked libraries are system only (`otool -L`).
7. `Sources` do not use KeyboardShortcuts' recorder (`RecorderCocoa`, `Recorder(`, `.shortcutValidation`) or `.description` (D20).
8. `codesign --verify --strict` passes.

## 6. Agent environment (nono)

Requirements for the author's nono setup (Plan Phase A, done with the nono skill):

Rule: every grant is limited to Kakel. If nono cannot limit a grant to Kakel, the agent does not get that grant.

| Need | Allowed scope | Not allowed |
|---|---|---|
| Launch Kakel | `open` for `~/Applications/Kakel.app` and `build/Kakel.app` only | `open` with any other app, file or URL |
| Read Kakel's log | read `~/Library/Logs/Kakel/` only (D25) | the rest of `~/Library`; `log show`, `log stream`, `log config` |
| Screenshots | none. The user sends screenshots when needed | `screencapture` |
| Files | repo read and write; `reference/` read | the rest of the home folder |
| Network | GitHub for SwiftPM resolve, if the user allows it | everything else |

Acceptance test for the setup (Phase 0):
- `make run` starts Kakel.
- `open -a Safari` fails.
- `open https://example.com` fails.
- `log show --last 1m` fails.
- `screencapture -x build/test.png` fails.
- `ls ~/Library/Logs` fails, and `make logs` prints Kakel's launch line.

If nono cannot limit `open` to Kakel: do not allow `open` at all. The user runs `make run` and `make install` himself. The agent keeps read access to `~/Library/Logs/Kakel/`.

## 7. Reuse from Clip

| Clip file | Kakel use |
|---|---|
| `Makefile` | Copy. Rename. `reset-tcc`: Accessibility only. Add `logs`. Keep `install` (waits for quit). |
| `scripts/bundle.sh` | Copy. Drop `--entitlements`. No resource bundle (D20). |
| `scripts/verify.sh` | Copy. Replace the checks with section 5. |
| `scripts/export-sessions.py` | Copy. Check the repo slug it reads. |
| `docs/FINDINGS.md` | Structure only: Current status, Machine, Phase status, Manual checklist per phase, Surprises, Open questions. |
| `.gitignore` | Copy. Add `reference/`. |
| `Sources/ClipApp/main.swift` | Copy without the SIGTERM handler. Kakel saves nothing on quit. |
| `Sources/ClipApp/StatusItemController.swift` | Model for the status item. Use `statusItem.menu` (left click opens the menu). Keep the warning lines at the top of the menu. |
| `Sources/ClipApp/Settings/SettingsWindowController.swift`, `SettingsComponents.swift`, `SettingsView.swift` | Reuse the window, the sidebar and the components. New panes (D17). |
| `Sources/ClipApp/Settings/LaunchAtLogin.swift` | Copy. |
| `Sources/ClipApp/Log.swift` | Pattern: subsystem from the bundle ID. |
| `Sources/ClipCore/HotKeyRules.swift` | Port the key rules into `ShortcutRules` (D23). |
| `Sources/ClipApp/HotKey.swift` | Not used (D3). |
| `Sources/ClipApp/Settings/ShortcutRecorder.swift` | Model for Kakel's own recorder (D20). It stores through `KeyboardShortcuts.setShortcut(_:for:)` and checks `ShortcutRules` first. |
| `README.md` | Layout reference for Kakel's README. |

## 8. Module layout

```
kakel/
  CLAUDE.md
  Makefile, local.mk (git-ignored), Package.swift, Package.resolved
  Resources/Info.plist, AppIcon.icon      the author's Icon Composer icon
  scripts/bundle.sh, verify.sh, export-sessions.py
  docs/DECISIONS.md, PLAN.md, FINDINGS.md
  NOTICE.md                              Rectangle MIT notice
  reference/                             git-ignored: rectangle/, clip/
  Sources/KakelCore/
    WindowAction.swift                   enum, stable raw strings, default shortcut data
    LayoutEngine.swift                   calculate(action, window, screen, settings) -> CGRect?
    Gaps.swift                           port of GapCalculation.applyGaps
    Coordinates.swift                    flip(rect, primaryMaxY)
    ScreenMath.swift                     screenContaining, ordered, next/previous
    DisplayTransfer.swift                port of Rectangle's DisplayTransfer
    Clamp.swift                          port of WindowFrameBounds.constrained
    WindowHistory.swift                  restore frames and the last action per window (D13, D14)
    RepeatCycle.swift                    size cycling (D14)
    ShortcutRules.swift                  duplicates and key rules
  Sources/KakelApp/
    main.swift, AppDelegate.swift, Log.swift
    Diagnostics/FileLog.swift            mirror of log lines to ~/Library/Logs/Kakel/kakel.log
    StatusItemController.swift           menu with actions, shortcuts, warnings
    Accessibility/AXPermission.swift     trust check, prompt, polling
    Accessibility/AXWindow.swift         AXUIElement wrapper
    Screens/ScreenProvider.swift         NSScreen -> [ScreenInfo], primaryMaxY
    Actions/ActionExecutor.swift         window -> screen -> core -> flip -> write -> clamp -> log
    Hotkeys/Shortcuts.swift              KeyboardShortcuts.Name per action, bind, disable while menu open
    Settings/                            Clip's window + GeneralPage, ShortcutsPage, LayoutPage, AboutPage, LaunchAtLogin, SettingsStore
  Tests/KakelCoreTests/
```

`KakelCore` must not import AppKit. Screens are plain structs: `ScreenInfo(frame: CGRect, visibleFrame: CGRect)`.

## 9. Risks and open questions

| # | Risk or question | Status | Mitigation |
|---|---|---|---|
| R1 | Ad-hoc signing drops the Accessibility permission after each rebuild. | Verified in Clip | D18. `make verify` fails on `cdhash`. |
| R2 | Coordinate errors on multi-display setups. | Verified in code (formula) | Pure tests with negative and offset screens. Always flip with `screens[0]`. |
| R3 | Apps with `AXEnhancedUserInterface` move slowly or ignore moves. | Verified in code | D7. |
| R4 | Minimum sizes and size steps (for example Terminal). | Verified in code | Read back and clamp (D6). Accept a small mismatch. |
| R5 | Size is clamped on a move to another display. | Verified in code | D6 retry. |
| R6 | A menu click makes Kakel active, so the action hits the wrong window. | Low risk: Rectangle and Clip use `NSStatusItem` menus (verified in code) | Phase 3 check. |
| R7 | The settings window opens behind other apps. | Solved in Clip (verified in Clip) | D17. |
| R8 | A hotkey pressed while the menu is open fires after it closes. | Verified in code (package docs) | Disable hotkeys while the menu is open. |
| R9 | Shortcut conflicts with other apps or the real Rectangle. | Known | Quit Rectangle (Phase A). D23 for duplicates inside Kakel. |
| R10 | `visibleFrame` can be stale after Dock changes. | Verified in code (Rectangle reads the Dock through AX to fix it) | Accept for v1. The log shows `visibleFrame`. |
| R11 | Shortcuts work while Mission Control is open and move a hidden window. | Verified in code (Rectangle issue #1739) | Accept for v1. |
| R12 | The `AXUIElement` hash is not stable for some apps, so Restore fails. | Not tested in 5 apps (the user seldom uses Restore, 2026-11-18) | Fix only if the user sees Restore fail. Fallback: match by pid and last placed frame. |
| R13 | The certificate expires (about one year). | External source; happened during Clip | Phase A checks the expiry date. Renewal needs one new Accessibility grant. |
| R14 | `SMAppService` needs approval, or fails from `~/Applications`. | Registration works from `~/Applications` (Phase 6). Logout/login not yet tested | Show `.requiresApproval` in Settings with a button to `SMAppService.openSystemSettingsLoginItems()`. Phase 6 logout/login check. |
| R15 | Swift 6 concurrency errors around AX and Carbon callbacks. | Low risk | `KakelApp` uses MainActor default isolation, as Clip and KeyboardShortcuts do. |
| R16 | SwiftPM's build sandbox fails inside nono. | Verified in Clip | `SWIFT_FLAGS=--disable-sandbox`. |
| R17 | KeyboardShortcuts' resource bundle is not found in the `.app`. The app stops when the Recorder appears. It can work by accident on the build Mac, because SwiftPM's accessor also looks in `.build`. | Confirmed (Phase 0): the accessor looks only in the `.app` root, which cannot be signed | D20: no bundle, own recorder, no `Shortcut.description`. Test: install, `swift package clean`, open Kakel and (Phase 4) Settings → Shortcuts. |
| R18 | SwiftPM must download KeyboardShortcuts, and nono may block the network. | To test (Phase 0) | The user runs `swift package resolve` once outside the sandbox (manual), or allows GitHub in nono. |
| R19 | nono cannot limit `open` to one app. | Confirmed (Phase A, nono 0.81.0): Seatbelt `lsopen` takes no path filter, and a symlink at `build/Kakel.app` launched another app | Fallback in section 6: no `open` grant. The user runs `make run` and `make install`. |
| R20 | A snapshot drawn by `cacheDisplay` can differ from the real window. | Confirmed (Phase 4): blank sidebar and page | Snapshots removed (D27). The user sends screenshots. |

## 10. Change log

**2026-11-18, Phase 7**
- App icon: The author's Icon Composer file `Resources/AppIcon.icon`. It shows four tiles as a glass layer on a purple gradient.
- `bundle.sh` compiles the icon with `xcrun actool`. actool writes `Assets.car` (the Liquid Glass icon) and `AppIcon.icns` (a flat fallback).
- `Info.plist` names the icon in `CFBundleIconName` and `CFBundleIconFile`. `bundle.sh` stops when actool names another icon. `make verify` checks the built app.
- Building the icon needs full Xcode. A code-drawn `.icns` came first and was replaced the same day. The glyph is Kakel's own shapes, not an SF Symbol (Apple's license does not allow SF Symbols in app icons).
- Size cycling moves into v1 (the user's request): D14 now cycles as in the author's Rectangle. `RestoreHistory` became `WindowHistory`, which also keeps the last action per window.

**2026-11-18, Phase 4**
- Default shortcuts are the author's Rectangle shortcuts (section 3).
- The user kept the key rules (D23), although the author's Rectangle has "Remove keyboard shortcut restrictions" on.
- Window snapshots removed (D27, R20): the images came out blank. The user sends screenshots instead. They can come back if development needs them.
- After v1, not in the first stable version (the author's choice): centering on Next/Previous Display (D11 stays for v1), moving the pointer with the window.

**2026-11-18, Phase 0**
- R19 confirmed: the agent has no `open` grant. The user launches Kakel (D26, section 6 fallback).
- R17 confirmed: no signable place for the KeyboardShortcuts resource bundle. The user chose option A: Kakel's own recorder, no bundle, no `Shortcut.description` (D3, D20, D23, `verify.sh` check 7).

**2026-11-18, agent access limited to Kakel**
- No `log show`, `log stream` or `screencapture` for the agent. They read the whole system log or the whole screen.
- Kakel mirrors its log lines to `~/Library/Logs/Kakel/kakel.log` (D25) and can write snapshots of its own settings window (D27). The agent reads only that folder.
- Screen Recording for the terminal is no longer needed. R20 now covers snapshot quality.

**2026-11-18, after the Clip retrospective**
- App named Kakel, bundle ID `local.boalbert.kakel`.
- Build: Clip's SwiftPM + `Makefile` + `bundle.sh` pipeline replaces the Xcode project (D19). The old risk "local package needs `project.pbxproj` edits" is gone.
- App shell: AppKit `NSStatusItem` + `NSMenu` from Clip replaces SwiftUI `MenuBarExtra` (D2). R6 and R7 drop to low risk or solved.
- Settings: Clip's window (D17).
- Hotkeys: KeyboardShortcuts stays, pinned `exact` (the author's choice). New: resource bundle (D20, R17), duplicate rules (D23), network for resolve (R18).
- New: logging rule (D25), agent environment (D26, section 6), `verify.sh` checks (section 5), reuse table (section 7), references in `reference/`.
- Certificate lifetime is about one year, not 7 days. The 7-day figure is for iOS provisioning profiles.
- Install path is `~/Applications`, as in Clip.

**2026-11-17, after the source review**
- File paths moved into folders. Frame write uses a mover chain. Enhanced UI default is `.automatic`. Next/previous display uses `DisplayTransfer`. Display order default is bands. Two-thirds shortcuts verified. KeyboardShortcuts is 3.1.0 with `initial:`. The Option-key restriction applied only to sandboxed apps. Maximize gets gaps. Center maximizes oversize windows. Deep link verified.

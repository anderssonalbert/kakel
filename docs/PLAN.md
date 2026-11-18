# Kakel: implementation plan

This plan is for a Claude Code agent. `docs/DECISIONS.md` gives the reasons for each choice (D1–D27, risks R1–R20). `CLAUDE.md` gives the hard rules.

**Status (2026-11-18):** Phases A to 6 are done. Phase 7 is in progress: size cycling is built and tested; the author's day of use is next. Details and open items: `docs/FINDINGS.md`, "Current status".

Rules for every phase:
- Each phase ends with a working build, `make test` and `make verify` passing, the manual checks done, and one git commit (or more).
- Do not start a phase before the previous phase's acceptance criteria pass. This includes the manual checks.
- Order inside a phase: `KakelCore` logic and tests first, then the app code.
- Steps marked **(manual)** need the user. Stop and ask for them.
- After each phase: `/code-review high`. Fix the findings, each in its own commit.
- Record every manual result and every surprise in `docs/FINDINGS.md` at once.
- Acceptance criteria describe what the user sees. Where a criterion says "the log shows", the agent checks it with `make logs`.

---

## Phase A: machine and repo setup (manual, the user, once)

**Goal:** the Mac can build and sign Kakel, and the agent starts with everything it needs.

Certificate:
1. `security find-identity -v -p codesigning` lists a **valid** Apple Development identity.
2. Open Keychain Access and check the certificate's expiry date. If it ends within a month, renew it first (Xcode → Settings → Accounts → Manage Certificates → + → Apple Development).

Repo:
3. Create the repo folder `kakel`. Run `git init`.
4. Put `CLAUDE.md` at the root, and `DECISIONS.md` and `PLAN.md` in `docs/`.
5. Create `local.mk` with `SIGN_IDENTITY = <SHA-1 fingerprint from step 1>`.
6. Clone the references (Phase 0 adds `reference/` to `.gitignore`):
   ```
   git clone git@github.com:rxhanson/Rectangle.git reference/rectangle
   git -C reference/rectangle checkout 8ab33d080b608f5196deaf5d1c34a5500f7aa0ce
   git clone ~/dev/repos/github.com/maccy-clone reference/clip
   ```
7. Decide: will the repo be public? Decided: private for now, kept ready to go public later. No home path or certificate name goes into a commit. The author's email as the git author is fine.

Agent sandbox (use the nono skill in Claude Code):
8. Set up the nono profile for this repo, as DECISIONS section 6 describes. Every grant is limited to Kakel:
   - `open` only for `Kakel.app`. Not any app, file or URL.
   - Read only `~/Library/Logs/Kakel/` (create the folder first). No `log show`, `log stream` or `screencapture`.
   - Repo read/write. `reference/` read.
   - GitHub for SwiftPM, if you allow network. Otherwise you run `swift package resolve` yourself in Phase 0.
9. Start Claude Code **at the repo root** inside that profile.
10. (Removed in Phase 4: window snapshots, D27.)

Other:
11. Quit the real Rectangle and any other window manager. Turn off their launch at login.
12. Note in `docs/FINDINGS.md` (Phase 0 creates it, so give the agent these values): `sw_vers`, `swift --version`, the certificate expiry date, the Clip commit in `reference/clip`, and your display setup (built-in only, or with external displays and how they are arranged).

**Acceptance:** step 1 lists a valid identity. Claude Code starts at the repo root in the nono profile.

## Phase 0: skeleton, build, signing and agent tooling

**Goal:** an empty menu bar app that builds, signs, installs and starts from the command line, and the agent can see it.

**Build:**
- `Package.swift`: swift-tools 6.2, `platforms: [.macOS(.v26)]`, KeyboardShortcuts `exact: "3.1.0"`, targets `KakelCore`, `KakelApp` (`.defaultIsolation(MainActor.self)`, depends on `KakelCore` and `KeyboardShortcuts`), `KakelCoreTests`.
- **(manual, if nono blocks the network)** the user runs `swift package resolve` outside the sandbox. Commit `Package.resolved`.
- `Resources/Info.plist` (DECISIONS section 5).
- From Clip (DECISIONS section 7): `Makefile` (add `logs`), `scripts/bundle.sh`, `scripts/verify.sh` (new checks, DECISIONS section 5), `scripts/export-sessions.py`, `.gitignore` (add `reference/`).
- `FileLog` (D25): every log line also goes to `~/Library/Logs/Kakel/kakel.log`. `make logs` in the `Makefile`.
- Resource bundle (D20, R17): read the generated `resource_bundle_accessor.swift` after a release build. Result: no signable path works, so Kakel ships without the bundle and `verify.sh` bans the code that reads it (the author's choice).
- `KakelApp`: `main.swift` + `AppDelegate` + `StatusItemController` with SF Symbol `square.grid.2x2` and a menu with "Quit Kakel".
- `docs/FINDINGS.md` from Clip's structure, with the author's values from Phase A step 12.
- `NOTICE.md` with Rectangle's MIT notice.

**Acceptance:**
- `make test` passes (one placeholder test). `make verify` passes all checks.
- `make install`: Kakel's icon is in the menu bar. No Dock icon. "Quit Kakel" quits it.
- `make logs` shows Kakel's launch line, with the bundle ID in plain text (not `<private>`).
- Resource bundle test: `make install`, then `swift package clean`, then open Kakel again. It starts and does not crash.
- Sandbox test (R19), all from DECISIONS section 6: `make run` works (the user runs it: the agent has no `open` grant). `open -a Safari`, `open https://example.com`, `log show --last 1m` and `ls ~/Library/Logs` all fail. `screencapture` failed in Phase A; do not run it again. `make logs` works. Record the results in `FINDINGS.md`. If a forbidden command works, stop and tell the user.
- Rebuild test: change one line, `make install` again. `codesign -d -r-` still shows no `cdhash`.
- `make verify` fails if you add a second package to `Package.swift` (test once, then revert).

## Phase 1: layout core (`KakelCore`, fully unit-tested)

**Goal:** every calculation Kakel needs exists as a pure, tested function.

**Read first:** `reference/rectangle/Rectangle/WindowCalculation/` (`WindowCalculation.swift` for `HalfSplitFrameCalculation`, the third, two-thirds, center, almost-maximize, maximize, gap and display-transfer files), `WindowMover/BestEffortWindowMover.swift`, `General/ScreenDetection.swift`, `WindowAction/WindowAction.swift`, `Managers/WindowManager.swift` (`reconcileHistory`, `restore`), `reference/clip/Sources/ClipCore/HotKeyRules.swift`.

**Build:**
- `WindowAction`: 19 cases with stable raw strings (`"leftHalf"`). These become the KeyboardShortcuts names. Default shortcut data per case (DECISIONS section 3).
- `LayoutEngine.place(action:windowFrame:screen:allScreens:settings:last:) -> Placement?` in Cocoa coordinates (named `calculate` until Phase 7, when `last:` was added for cycling). `nil` for Restore, and for display moves with one screen.
- `Gaps`, `Coordinates`, `ScreenMath`, `DisplayTransfer`, `Clamp` (DECISIONS section 8).
- `RestoreHistory<Key: Hashable>` (now `WindowHistory`): `willApply(key, currentFrame)`, `didApply(key, resultingFrame)`, `restoreFrame(key)` (D13). Since Phase 7 also `lastAction(key, currentFrame)`, and `didApply` takes the pressed action and the shape used (D14).
- `ShortcutRules`: duplicates across actions, plus Clip's key rules (D23).

**Tests:**
- Each action on 1440×900 and 2560×1415 landscape and on 1440×2560 portrait, with a menu bar inset (`visibleFrame` lower than `frame`). Also a notch-height menu bar inset (about 38 pt).
- Odd sizes (width 1441) for `floor` and edge alignment.
- Gap 0 and gap 10 for halves, corners, thirds, Maximize. Almost Maximize and Center ignore gaps.
- Center: small window; too tall; too wide and too tall (gives `V`).
- Flip round trip. A secondary screen with a negative origin (`x: 1512, y: -235`).
- `screenContaining`: fully inside; split 70/30; outside all screens.
- Ordering: 2 screens; 3 side by side; 1 stacked above.
- All cases from Rectangle's `RectangleTests/DisplayTransferTests.swift`.
- Restore: first action saves; a second action keeps the first saved frame; a manual move between actions replaces it; restore on an unknown key gives `nil`.
- Rules: a duplicate is found; ⌥-only is refused; ⌘C is refused; F5 alone is allowed.

**Acceptance:** `make test` passes. Every `WindowAction` case has a test. No AppKit import in `KakelCore`.

## Phase 2: Accessibility permission

**Goal:** Kakel asks for the permission and knows when it has it.

**Read first:** `reference/rectangle/Rectangle/AccessibilityAuthorization/`.

**Build:**
- `AXPermission`: `isTrusted`, a prompt once, polling every 0.5 s.
- Menu warning line "Kakel needs Accessibility access", plus "Open Accessibility Settings…" (deep link). Both disappear when trusted.
- Log the trust state at launch and when it changes.

**Acceptance (manual: The user grants the permission):**
- First launch: macOS shows the Accessibility prompt. The menu shows the warning.
- After the user grants access, the warning disappears within 1 s, without a relaunch. The log shows "trusted: true".
- After `make install` of a rebuild, the log shows "trusted: true" at launch, and the menu has no warning.

## Phase 3: move windows from the menu

**Goal:** every action works from the menu on the front window, on one display.

**Read first:** `General/AccessibilityElement.swift`, `Utilities/AXExtension.swift`, `Utilities/CGExtension.swift`, `WindowMover/*.swift`.

**Build:**
- `AXWindow`: front window (D5), frame read, `setFrame` with size → position → size inside the enhanced-UI wrapper (D7), settable check, role check, messaging timeout (D22).
- `ScreenProvider`: `NSScreen.screens` → `[ScreenInfo]`, `primaryMaxY`. Read on every action.
- `ActionExecutor.run(action)`: window → screen → `LayoutEngine` (applies gaps) → flip → write → read back → clamp → `WindowHistory`. Log one line per action (D25). Beep when there is no window.
- Menu: one item per action, grouped (halves, corners, thirds, maximize/center, restore, displays), then "Settings…" (disabled until Phase 4), then "Quit Kakel".

**Acceptance (manual: The user clicks the menu items):**
- Left Half, Right Half, a corner, First Third, Maximize, Almost Maximize and Center each put the window where the name says. Test in Finder, Safari, Terminal, a Chromium browser and one Electron app.
- The action moves the app that was in front before the menu opened, not Kakel (R6).
- For each click, the log shows calculated = resulting (±1 pt; Terminal can differ by its character grid).
- A Finder sheet or a fixed-size window does not cause a crash or an error loop.

## Phase 4: global shortcuts and the Shortcuts page

**Goal:** all actions work from the keyboard. The user can see and change the shortcuts.

**Read first:** `reference/clip/Sources/ClipApp/Settings/SettingsWindowController.swift`, `SettingsComponents.swift`, `SettingsView.swift`. Screenshot of the target look: `reference/clip/docs/images/settings.png`.

**Build:**
- `Shortcuts.swift`: one `KeyboardShortcuts.Name` per action with `initial:` defaults. In `onTrusted`: `onKeyDown(for:)` → `ActionExecutor.run`.
- Menu items show their shortcut with `setShortcut(for:)`. Disable all hotkeys in `menuWillOpen`, enable them in `menuDidClose` (R8).
- At launch, run `ShortcutRules` on the stored shortcuts. Show a menu warning line for each duplicate.
- `ShortcutRecorder` (D20): Kakel's own recorder, adapted from Clip's `Settings/ShortcutRecorder.swift`. It builds a `Shortcut(event:)`, checks `ShortcutRules`, then calls `KeyboardShortcuts.setShortcut(_:for:)`. It formats the shortcut text itself. Never `Shortcut.description` or `"\(shortcut)"`.
- Settings window: Clip's window with the sidebar. This phase adds only the **Shortcuts** page: one `ShortcutRecorder` per action, grouped like the menu. A "Restore Defaults" button resets every action's shortcut with `KeyboardShortcuts.reset`.
- Resource bundle test (R17): `make install`, `swift package clean`, open Settings → Shortcuts and record a shortcut. Kakel does not crash.

**Acceptance:**
- Each default shortcut works in at least 3 apps (manual).
- The menu shows each shortcut next to its item.
- In Settings → Shortcuts, the user changes Left Half to another key. The new key works at once and after a relaunch. The old key does nothing (manual).
- The user records a shortcut that another Kakel action uses. Kakel refuses it and names the other action (manual).
- "Restore Defaults" brings back ⌃⌥↑ for Left Half (manual).
- The settings window opens in front of the current app (manual).
- The Shortcuts page lists all 19 actions with their shortcuts (the user sends a screenshot; the agent checks it).

## Phase 5: multiple displays and Restore

**Goal:** actions use the right display. Next/Previous Display and Restore work.

If the user has only one display, test the display part with an external display, or an iPad as a second display (Sidecar). If none is available, mark the display checks "not tested" in `FINDINGS.md` and continue.

**Build:**
- `ActionExecutor`: convert the AX frame to Cocoa, pick the screen (D9), calculate, flip with `screens[0]`, cross-display retry (D6), clamp.
- Next and Previous Display with `DisplayTransfer` (D11).
- Restore with `WindowHistory` keyed by `AXUIElement` (D13).

**Acceptance (manual):**
- With two displays, one placed lower or higher than the other: every action lands on the display that holds most of the window.
- Next and Previous Display move a left-half window to the left half of the other display, and a maximized window stays maximized.
- No window ends partly off-screen.
- A window moved to the larger display gets its full size. If macOS limited it, the log shows `retried` and `match` (D6).
- Restore, one quick check in one app (the user seldom uses Restore, 2026-11-18): Restore after Left Half then Maximize puts the window back where it was before Left Half. Restore on a window Kakel never moved: a beep, nothing moves.
- The hand-moved case and the 5-app round (R12) are covered by unit tests only. Fix R12 if the user sees Restore fail.

**Before Phase 6:** no `/ultrareview` (the user's choice, 2026-11-18). The user may run it once the whole project is done.

## Phase 6: settings pages, launch at login, README

**Goal:** the full settings window, and Kakel starts after login.

**Build:**
- Pages, in sidebar order:
  - **General:** launch at login (Clip's `LaunchAtLogin`, shows the real `.status`; if `.requiresApproval`, a button that calls `SMAppService.openSystemSettingsLoginItems()`), Accessibility status with "Open Accessibility Settings…".
  - **Shortcuts:** from Phase 4.
  - **Layout:** gap size 0–30 pt (stepper), almost-maximize size 50–100 % (slider, default 90 %).
  - **About:** version, Rectangle credit (MIT), link-free text.
- `SettingsStore` for `gapSize` and `almostMaximizeRatio`. `ActionExecutor` reads them on each action.
- `README.md` in the layout of `reference/clip/README.md`: what Kakel does, build and install, the permission, the shortcut table, credits.

**Acceptance:**
- Each page matches the look of Clip's settings (the user sends a screenshot of each page; the agent compares layout and text with `reference/clip/docs/images/settings.png`; the user confirms colors and blur by eye).
- Gap 10: Left Half leaves a 10 pt gap at the screen edges and 5 pt next to a Right Half window (manual).
- Almost Maximize at 80 % gives a window 80 % of the screen size, centered (manual).
- Launch at login on, log out, log in: Kakel is in the menu bar (manual, R14).
- The README builds the app when you follow it from a clean clone (agent, inside the sandbox).

## Phase 7: polish and final check

**Goal:** daily-use quality.

**Build:**
- Fix everything in `FINDINGS.md` that is marked open and in scope. (2026-11-18: none was left.)
- Size cycling, as in the author's Rectangle (D14). Added at the author's request before the day of use. **Done, reviewed and tested (2026-11-18).**
- README: list every Accessibility call Kakel makes, and why. **Done (2026-11-18).**
- Final `make verify`, `/code-review high` over the whole project, after the day of use.
- Update `FINDINGS.md` "Current status".

**Acceptance:**
- Size cycling works as in the author's Rectangle (manual). **Pass (2026-11-18).**
- One day of normal use with no crash and no stuck hotkey (manual).
- `make logs` after that day shows calculated = resulting for normal apps.
- `FINDINGS.md` lists every manual check with a date and a result.

---

## Manual steps for the user, by phase

| Phase | Step |
|---|---|
| A | Certificate check, repo, `local.mk`, references, nono profile with the nono skill (Kakel-only grants), quit Rectangle, machine values |
| 0 | `swift package resolve` outside the sandbox, if needed. Look at the menu bar icon. |
| 2 | Grant Accessibility. |
| 3 | Click each menu action in 5 apps. |
| 4 | Press each shortcut. Change, duplicate and reset a shortcut. Check that Settings opens in front. |
| 5 | Display checks. Restore in one app (the user seldom uses Restore). |
| 6 | Look at each settings page. Gap and size checks. Logout and login. |
| 7 | Test size cycling. One day of use. |

## Open questions and where they are answered

| Question | Phase |
|---|---|
| Can nono limit `open` to Kakel? (R19) | A (answered: no; the user launches Kakel) |
| Where does SwiftPM look for the KeyboardShortcuts bundle? (R17) | 0 (answered: `.app` root only; Kakel ships without it) |
| Does nono allow SwiftPM to reach GitHub? (R18) | 0 (answered: yes) |
| Does a menu click keep the other app in front? (R6) | 3 (answered: yes) |
| How close is a snapshot to the real settings window? (R20) | 4 (answered: blank; snapshots removed) |
| Is the `AXUIElement` hash stable enough for Restore? (R12) | 5 (tested in one app only; fix if Restore fails) |
| Does launch at login work from `~/Applications`? (R14) | 6 (registration works; logout/login still to test) |

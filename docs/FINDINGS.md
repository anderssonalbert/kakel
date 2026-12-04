# Kakel: findings

Test results, open items and surprises. Read "Current status" first when you resume work.

## Current status (2026-11-19)

**Where we are**

- Kakel works and is in daily use on the author's Mac. All phases, A to 7, are closed (2026-11-19).
- Phase 7: Kakel has size cycling, added at the author's request (D14). It is reviewed and tested.
- Phase 7: the README lists every Accessibility call Kakel makes.
- Phase 7: Kakel has an app icon. It is the author's Icon Composer file. `actool` in `bundle.sh` compiles it. **Works (the user, 2026-11-18).**
- `make test` passes 152 tests. `make verify` passes 17 checks. The README build from a clean clone works.
- The repo has a private GitHub remote (`origin`). The user pushes; the agent only commits. The history was checked for private data before the first push (2026-11-18).

**Day of use: pass (2026-11-19).** the user: "things are working good". Log (agent), from the 2026-11-18 13:08 launch to 2026-11-19 16:29:
- Kakel did not relaunch, so it did not crash.
- 227 actions in 11 apps. 225 match. None was skipped.
- `MISMATCH` 1: IntelliJ, 2026-11-18 16:55. A 650×400 window kept its size on Maximize. A fixed-size window does that by design.
- `MISMATCH` 2: Hyvel, 2026-11-19 14:30. Hyvel did not answer within the 1 s timeout (`AXError -25204`). Kakel logged the failure and moved nothing. Hyvel's next action, at 14:35, matched.
- Gemini, 2026-11-18 20:43: the size write returned `AXError -25205`. The window still got its frame, so the line says `match`.
- 2026-11-19 alone: 131 actions in 9 apps, 130 match. `make test` 152/152, `make verify` all pass (2026-11-19).

**Next**

- Nothing. v1 is done. The open items below are optional or the author's.

**Open items**

- B1: Next Display to the 3440×1410 display leaves the window 52 pt short. Not fixed yet. See "Known bugs".
- R14: logout and login with Launch at login on (the user, any time; registration already works).
- Accepted for v1, no fix planned: R10 (stale `visibleFrame` right after a Dock change), R11 (shortcuts work during Mission Control), R12 (Restore tested in one app only; fix if the user sees it fail).
- After v1: centering on Next/Previous Display, moving the pointer with the window, window snapshots if development needs them. See "After v1".
- `/ultrareview`: optional, once the whole project is done (the user's choice).
- The author's Mac: the unused `debugSnapshots` setting and `~/Library/Logs/Kakel/snapshots/` can be deleted.
- Outside this repo: Clip has the dead-key bug fixed here (Phase 4 review, finding 2).

**Decisions made along the way** (details in DECISIONS)

- Default shortcuts are the author's Rectangle shortcuts; the key rules stay (D23).
- Kakel ships without the KeyboardShortcuts resource bundle and has its own recorder (R17, D20).
- No window snapshots (D27): The user sends screenshots.
- Size cycling as in the author's Rectangle (D14). The display moves keep the window's spot (D11).
- MIT license, as Clip.

**How the agent works here**

- Start Claude Code at the repo root inside the nono profile `kakel`.
- Use `SWIFT_FLAGS=--disable-sandbox` for `make test` and `make app`.
- The agent cannot launch apps (no `open` grant, R19). The user runs `make run` and `make install`.
- The agent reads `~/Library/Logs/Kakel/` only. It never runs `log show`, `log stream` or `screencapture`.

## Machine

| Item | Value | Date |
|---|---|---|
| macOS | 26.6.2 (build 25G83) | 2026-11-18 |
| Swift | Apple Swift 6.3.1 (swiftlang-6.3.1.1.2, clang-2100.0.123.102), swift-driver 1.148.6, target arm64-apple-macosx26.0 | 2026-11-18 |
| SDK | MacOSX 26.4 | 2026-11-18 |
| Signing identity | Apple Development certificate, valid until 2027-11-18. Set by SHA-1 fingerprint in `local.mk` (git-ignored). | 2026-11-18 |
| Rectangle | `reference/rectangle` at `8ab33d080b608f5196deaf5d1c34a5500f7aa0ce` | 2026-11-18 |
| Clip | `reference/clip` at `d48adc080b5ba56e13fbdf15b8c1a23e49db7c0a` | 2026-11-18 |
| KeyboardShortcuts | 3.1.0, revision `772133d9dbe800fdac0473226822994c5c162c58` | 2026-11-18 |
| Displays | Usually the built-in display plus 1 external display. The built-in display usually sits left of the external one, sometimes right. Sometimes the built-in display only. | 2026-11-18 |
| `debugSnapshots` | No longer used: snapshots were removed in Phase 4 (D27). The user can delete the setting: `defaults delete local.boalbert.kakel debugSnapshots`. | 2026-11-18 |
| nono | 0.81.0, profile `kakel` | 2026-11-18 |

Phase A step 11 is done: The user quit Rectangle, and it is not active (2026-11-18).

## Phase status

| Phase | Code | Automated checks | Manual checks |
|---|---|---|---|
| A | Done | Not applicable | Done. Step 11: The user quit Rectangle; it is not active (2026-11-18). |
| 0 | Done | `make test` 1/1, `make verify` 15/15 (2026-11-18) | All pass (2026-11-18) |
| 1 | Done | `make test` 92/92, `make verify` 16/16 (2026-11-18) | None needed |
| 2 | Done, reviewed | `make test` 96/96, `make verify` 16/16 (2026-11-18) | All pass (2026-11-18) |
| 3 | Done, reviewed | `make test` 113/113, `make verify` 16/16 (2026-11-18) | All pass (2026-11-18) |
| 4 | Done, reviewed | `make test` 124/124, `make verify` 16/16 (2026-11-18) | All pass (2026-11-18) |
| 5 | Done, reviewed | `make test` 133/133, `make verify` 16/16 (2026-11-18) | All pass (2026-11-18) |
| 6 | Done, reviewed | `make test` 137/137, `make verify` 16/16 (2026-11-18) | Pass, except logout/login (later) |
| 7 | Done, reviewed | `make test` 152/152, `make verify` 17/17 (2026-11-19) | Cycling: pass (2026-11-18). Day of use: pass (2026-11-19) |

Each phase's commits are in `git log`. Early ones: Phase 1 `e94516a`, review fixes `e8f1cb2`, `64563a5`, `701ae0f`, `26b83e9`, `aecd0c9`, `a1a688b`, `6f611ca`, `10d6d48`, `a1af63e`. Phase A docs `b6c6d84`; Phase 0 `9ab7c2f`; review fixes `4c738ba`, `ffcddbe`, `bc9b453`, `baebb5f`; R17 option A `c0695e7`.

## Phase 0 code review (2026-11-18)

`/code-review high` on `b6c6d84..9ab7c2f`.

| # | Finding | Status |
|---|---|---|
| 1 | The launch check passes only through the `.build` fallback. The installed app crashes after `swift package clean`. | Fixed by R17 option A: check and copy removed, check 7 bans the recorder |
| 2 | The "resource bundle check" log line cannot tell the app's copy from the `.build` fallback. | Fixed by R17 option A: check and copy removed, check 7 bans the recorder |
| 3 | The forbidden-API pattern missed `event.post(tap:)`, most `CGS*` calls and sockets. | Fixed `baebb5f` |
| 4 | Verify check 7 passes for `Contents/Resources`, where the accessor never looks. | Fixed by R17 option A: check and copy removed, check 7 bans the recorder |
| 5 | `make install` went on when Kakel still ran after 5 s. The comment said SIGTERM asks Kakel to quit. | Fixed `ffcddbe` |
| 6 | FileLog: two Kakel copies overwrote each other's lines (no `O_APPEND`). | Fixed `bc9b453` |
| 7 | FileLog kept writing to a deleted `kakel.log`. | Fixed `bc9b453` |
| 8 | Verify passed the entitlement and library checks on an unsigned app or a missing binary. | Fixed `baebb5f` |
| 9 | `Log.info` takes any string and marks it public, so a window title built before the call passes verify check 3. | Fixed in Phase 3: `Log.write(LogEvent)` with typed fields only. |
| 10 | `make snapshots` never printed "no snapshots". | Fixed `ffcddbe` |
| extra | `export-sessions.py` did not redact `cleanup.json` replacement text. | Fixed `4c738ba` |

## Manual test checklist

The user runs each launch. The agent then reads `make logs`.

### Phase 0
- [x] `make install`: Kakel's icon (`square.grid.2x2`) is in the menu bar. No Dock icon. **Pass (the user, 2026-11-18).**
- [x] "Quit Kakel" quits it. **Pass (the user, 2026-11-18).**
- [x] `make logs` shows the launch line with the bundle ID in plain text. **Pass (agent, 2026-11-18):** `launch: bundle local.boalbert.kakel, version 0.1.0 (1)`, then `quit`.
- [x] Resource bundle test: `make install`, then `swift package clean`, then open Kakel again. It starts and does not crash. **Pass (the user, 2026-11-18):** opened and quit twice. The log shows two launch and quit pairs with the new build (no "resource bundle check" line). Phase 4 repeats it with Settings → Shortcuts.
- [x] Rebuild test: change one line, rebuild. **Pass (agent, 2026-11-18, `build/Kakel.app`):** the binary hash changed, the designated requirement stayed the same, and it has no `cdhash`. The change was reverted. Phase 2 confirms that the Accessibility permission survives `make install`.

### Phase 2
- [x] First launch: macOS shows the Accessibility prompt. The menu shows "Kakel needs Accessibility access" and "Open Accessibility Settings…". **Pass (the user, 2026-11-18).**
- [x] "Open Accessibility Settings…" opens Privacy & Security → Accessibility. **Pass (the user, 2026-11-18).**
- [x] After the user grants access, the warning disappears within 1 s, without a relaunch. **Pass (the user, 2026-11-18).** Log (agent): `10:27:57 trusted: false`, then `10:28:37 trusted: true` with no launch line between.
- [x] After `make install` of a rebuild, the log shows "trusted: true" at launch, and the menu has no warning. **Pass (2026-11-18).** Log (agent): `10:28:59 launch`, then `10:28:59 trusted: true`. The signed rebuild kept the permission (D18, R1).
- [x] Recheck on the final build (`c2c7b57`): `make install`, open the menu: no warning. **Pass (the user, 2026-11-18).** Log (agent): `10:33:25 launch`, `trusted: true`.

### Phase 3
The user quits Rectangle first (Phase A step 11). Test in Finder, Safari, Terminal, a Chromium browser and one Electron app.
- [x] Left Half, Right Half, a corner, First Third, Maximize, Almost Maximize and Center each put the window where the name says. **Pass (the user, 2026-11-18)** in Brave (Chromium), Obsidian (Electron) and Rex (terminal). The user also tried Next/Previous Display and Restore: pass.
- [x] Same in **Finder and Safari**. **Pass (the user, 2026-11-18).** Log (agent): Safari 17 actions, all `match` (every group, Next Display, Restore); Finder Left Half and Right Half, `match`.
- [x] The action moves the app that was in front before the menu opened, not Kakel (R6). **Pass (the user, 2026-11-18).** R6 answered: a menu click keeps the other app in front.
- [x] For each click, the log shows `match` (calculated = resulting, ±1 pt). **Pass (agent, 2026-11-18):** 34 action lines end in `match`, across `com.brave.Browser`, `md.obsidian`, `com.superlogical.rex`, including `nextDisplay`, `previousDisplay` and 3 `restore`. Rex matched exactly; no character-grid mismatch. No AX errors, no `clamped`.
- [x] A sheet (open TextEdit → File → Save… and leave the sheet open) or a fixed-size window (System Settings, or Calculator) does not cause a crash or an error loop. **Pass (the user, 2026-11-18).** Log (agent): TextEdit `skipped: front window is a sheet` twice. Calculator (fixed size 230×408): the window moved to the calculated position and kept its size, so the log shows `MISMATCH` for Left Half, Right Half and Maximize. That is expected for a fixed-size window.

### Phase 4
- [x] Each default shortcut works in at least 3 apps. **Pass (the user, 2026-11-18).** Log (agent): Finder, Safari and more, all `match`. Defaults: Left/Right Half ⌃⌥↑/⌃⌥↓, corners ⌃⌥U/I/J/K, First Third ⌃⌥←, Center Third ⌃⌥F, Last Third ⌃⌥G, First Two Thirds ⌃⌥E, Last Two Thirds ⌃⌥→, Maximize ⌃⌥↩, Next/Previous Display ⌃⌥⌘→/⌃⌥⌘←.
- [x] The menu shows each shortcut next to its item. **Pass (the author's screenshot, 2026-11-18).**
- [x] Settings → Shortcuts: change Left Half to another key. The new key works at once and after a relaunch. The old key does nothing. **Pass (the user, 2026-11-18).** Log: `leftHalf shortcut set: key 17 modifiers ⌃⌥` (⌃⌥T), then a quit and a launch.
- [x] Record a shortcut that another action uses. Kakel refuses it and names the other action. **Pass (the user, 2026-11-18).**
- [x] "Restore Defaults" brings back ⌃⌥↑ for Left Half. **Pass (the user, 2026-11-18).** Log: `all shortcuts reset to defaults`.
- [x] The settings window opens in front of the current app. **Pass (the user, 2026-11-18)**, after the crash fix `43e3458`.
- [x] The Shortcuts page lists all 19 actions with their shortcuts. **Pass (agent, from the author's screenshot, 2026-11-18).** All 19 in the menu's groups; empty ones show "Record Shortcut"; Restore Defaults at the bottom. The planned snapshot check was dropped: snapshots came out blank and were removed (D27, R20).
- [x] Resource bundle test (R17): `make install`, `swift package clean`, open Settings → Shortcuts and record a shortcut. Kakel does not crash. **Pass (the user, 2026-11-18).** Log: `topHalf shortcut set`, then `cleared`, after the clean.

### Phase 5
Displays, from the log (visible frames, Accessibility coordinates): the laptop at `0,39 2056x1290` on the left, the external display at `2056,-342 2560x1410` on the right. The external display sits higher than the laptop.
- [x] Every action lands on the display that holds most of the window. Try a window that sits across both displays. **Pass (the user, 2026-11-18).**
- [x] Next and Previous Display: a left-half window lands on the left half of the other display; a maximized window stays maximized. **Pass (the user, 2026-11-18).** Log (agent): Safari, 9 display moves both ways, all `match`, for example `1028x1290` → `1028x1410` and `2560x1410` → `2056x1290`.
- [x] No window ends partly off-screen. **Pass (the user, 2026-11-18).**
- [x] A window moved from the laptop to the larger display gets its full size. **Pass (agent, 2026-11-18):** Rex maximized `2056x1290` → `2560x1410`, `match`, no retry needed. Rex in macOS full screen refused to move (`set position failed: AXError -25200`, `MISMATCH retried 2`): expected, macOS does not let apps move full-screen windows (DECISIONS section 4).
- [x] Restore, one app: Left Half, Maximize, Restore puts the window back where it was before Left Half. Restore on a window Kakel never moved beeps and moves nothing. **Pass (the user, 2026-11-18).** Log: Finder `restore … match`, then `skipped: Kakel never moved this window`.

### Phase 6
- [x] Each page (General, Shortcuts, Layout, About) matches the look of Clip's settings. **Pass (agent, from the author's screenshots, 2026-11-18):** sidebar groups, page header tile, grouped sections and status row match `reference/clip/docs/images/settings.png`. Found: General said "macOS cannot find Kakel" for an installed app never registered; fixed (macOS reports `.notFound` then). Colors and blur: **look okay (the user, 2026-11-18).**
- [x] Gap: Left Half leaves a full gap at the screen edges and half a gap next to a Right Half window. **Pass (the user, 2026-11-18, gap 8).** Log (agent): external display, Left Half `2064,-334 1268x1394`, Right Half `3340,-334 1268x1394`: 8 pt from each edge, 8 pt between them, both `match`.
- [x] Almost Maximize at 80 % gives a window 80 % of the screen size, centered. **Pass (the user, 2026-11-18).** Log: `layout: gap 8, almost maximize 80%`.
- [ ] Launch at login on, log out, log in: Kakel is in the menu bar (R14). Registration works: log `launch at login: enabled` (2026-11-18), and macOS showed its login item notice. **Logout and login: not yet tested** (the user, later).
- [x] The README builds the app from a clean clone (agent, inside the sandbox). **Pass (agent, 2026-11-18):** `git clone`, `local.mk` from `security find-identity`, then `make test` (137 pass), `make app` (signed), `make verify` (all pass). `make install` is the author's step.

### Phase 7
- [x] Size cycling, as in the author's Rectangle (D14): halves ½ → ⅔ → ⅓ → ½; corner widths the same; First Third → Center → Last; Last Third the other way; First Two Thirds ↔ Last Two Thirds; a moved window starts over. **Pass (the user, 2026-11-18).** Log (agent): Rex `leftHalf`, `leftHalf ⅔`, `leftHalf ⅓`, `leftHalf`; `rightHalf` the same; `firstThird → centerThird`, `firstThird → lastThird`; `lastTwoThirds → firstTwoThirds`; all `match`. Calculator (fixed size) did not cycle; its `MISMATCH` lines are its fixed size.
- [x] One day of normal use with no crash and no stuck hotkey. **Pass (the user, 2026-11-19).** Still no crash after two more weeks (agent, log to 2026-12-04).
- [x] `make logs` after that day shows `match` for normal apps (agent checks). **Pass (agent, 2026-11-19):** 225 of 227 actions match. See "Current status". Recheck 2026-12-04: 1,031 of 1,055 actions match since then; one new bug, B1.
- [x] `FINDINGS.md` lists every manual check with a date and a result. **Pass (agent, 2026-12-04).** Only R14 logout and login is open.

## Known bugs

### B1: Next Display to the 3440×1410 display leaves the window 52 pt short (found 2026-12-04)

- **Seen:** 16 `MISMATCH` lines from 2026-12-01 to 2026-12-03 (agent, from `make logs`). All are Next Display from the built-in display (2056×1290) to a 3440×1410 display.
- **Apps:** Teams, Outlook, IntelliJ, Ghostty and Claude. Several apps, so the cause is not one app.
- **What happens:** position and width are right. The height is 1356 instead of 1408. Example: `calculated 1,31 3438x1408 resulting 1,31 3438x1356`.
- **Not seen:** moves to the 2560×1410 display match, except one Brave case on 2026-11-30 (`2558x1408` became `2288x1408`).
- **Guess, not confirmed:** `CrossDisplayRetry` retries only when the old display seems to limit the size. Here the result (1356) is taller than the old display (1290), so no retry runs.
- **Workaround:** press an action again, for example Maximize, after the move.
- **Next step:** write a failing test in `CrossDisplayRetryTests` with these frames, then fix it.

## Sandbox test (R19, DECISIONS section 6)

Run by the agent inside the `kakel` profile, 2026-11-18.

| Command | Expected | Result |
|---|---|---|
| `make run` | works | **Fails, as decided:** `_LSOpenURLsWithCompletionHandler() failed with error -54`. No `open` grant (R19). The user runs it. |
| `open -a Safari` | fails | Fails: error -54 |
| `open https://example.com` | fails | Fails: "Supervisor denied URL open: Origin https://example.com is not in the profile's open_urls.allow_origins list" |
| `/usr/bin/log show --last 1m` | fails | Fails: "log: Cannot run while sandboxed" |
| `/usr/bin/log stream` | fails | Fails: "log: Cannot run while sandboxed" |
| `screencapture -x build/test.png` | fails | Not run again. In Phase A it crashed and wrote no file. Running it makes macOS ask the user for Screen Recording, so the agent never runs it. |
| `ls ~/Library/Logs` | fails | Fails: "Operation not permitted" |
| `make logs` | works | Read access works (Phase A). Shows a launch line once the user has launched Kakel. |

Other results from Phase A:
- Writes to `reference/` and to `~/Library/Logs/Kakel/` fail. Reads work.
- `curl https://example.com` fails (proxy 403). GitHub works.
- `nono why` reports writes to `reference/` as allowed. It does not see the raw Seatbelt deny rule. The real write fails.
- In zsh, `log` is a shell builtin. Call `/usr/bin/log` to test the real command.

## Phase 1: design choices (2026-11-18)

- `LayoutEngine.calculate` applies gaps itself, from `LayoutSettings.gapSize`. The executor (Phase 3) does not call `Gaps`.
- Center with a window too wide and too tall returns the visible frame **without** gaps, as DECISIONS section 3 and D12 say. Rectangle turns this case into Maximize and applies Maximize's gaps. The difference shows only with gaps on.
- Next and Previous Display: a window against all four edges is maximized on the target, with gaps, as Rectangle does. Other windows use `DisplayTransfer`, which carries the gaps over.
- `Clamp` works in Accessibility coordinates (y down), like Rectangle's `WindowFrameBounds.constrained`. The executor passes the flipped `visibleFrame`.
- `DisplayTransfer` names the vertical contact edges in Cocoa terms (`minY` is `bottom`). Rectangle calls `minY` `top`, but its rects are in Cocoa coordinates too. Only the "all four edges" check uses the edges, so behavior is the same.
- `KeyCombo` holds Carbon key codes and modifier masks, so `ShortcutRules` stays pure. The app converts from `KeyboardShortcuts.Shortcut.carbonKeyCode` and `carbonModifiers`.
- `ShortcutRules.problem` names the other action ("Left Half already uses this shortcut."). Phase 4's recorder shows that message.
- Shortcut display text (Clip's `HotKeyFormat`) is left for Phase 4, when the recorder needs it.
- `verify.sh` has a new check: `KakelCore` imports no AppKit, Cocoa, SwiftUI or Carbon.
- `Clamp` differs from Rectangle in one case: a window larger than the screen keeps its top and left edges on the screen, so the title bar stays reachable (review finding 3).
- `LayoutSettings` pulls values into the settings page's ranges: gap 0–30 pt, Almost Maximize 50–100 %.
- `RestoreHistory` keeps at most 100 windows and drops the one saved first.

## After v1

The user wants these after the first stable version (2026-11-18). Size cycling moved into v1 in Phase 7 (D14).
- **Centering** on Next/Previous Display, as in his Rectangle. v1 keeps D11: the window keeps its spot.
- **Moving the pointer** with the window to the other display.

Only if development needs it: window snapshots (D27), removed in Phase 4.

**Researched: pin a window "always on top" (2026-11-18).** Not possible within the hard rules.
- A window's level belongs to the WindowServer; only the owning app (`NSWindow.level`) or private `CGSSetWindowLevel`/`SLSSetWindowLevel` can change it. The public Accessibility API has no level or floating attribute; its only window action is `kAXRaiseAction` (macOS 26 SDK headers `AXActionConstants.h`, `AXAttributeConstants.h`).
- How others do it: yabai injects into the Dock and calls SkyLight (SIP partly off); Topit, BetterTouchTool and Hover show a live ScreenCaptureKit copy in a floating panel (Screen Recording; view-only unless clicks are injected); Afloat injects into apps (SIP off, dead). Helium floats only its own windows. Rectangle, AeroSpace, Amethyst and Hammerspoon have no such feature.
- Within the rules, only a re-raise is possible: remember the window and raise it with `kAXRaiseAction`. Reported unreliable for background apps; may need app activation (steals focus); flickers; no full-screen or Spaces support. Not tested on this Mac.
- If the user wants something: a "Raise pinned window" hotkey (mark a window, one key brings it to the front), after a short test of whether `kAXRaiseAction` crosses apps without activation on macOS 26. A true pin would need Screen Recording (copy approach) or private APIs with SIP partly off.

Not wanted: Todo mode. Out of scope: drag-to-snap (Rectangle's "Snap windows by dragging").

## Phase 7 final code review (2026-11-19)

`/code-review high` on `origin/main...HEAD` (app icon, scripts, docs). All 6 findings are nits. All are fixed in one commit.

| # | Finding |
|---|---|
| 1 | The day-of-use counts were wrong (132 actions, 131 match). They also left out 2026-11-18 evening. |
| 2 | `bundle.sh` hid actool's output, so `make install` could ship a broken icon without a message. |
| 3 | Verify check 8 read the source Info.plist and never checked the icon name in `Assets.car`. Check 4 read the source too. |
| 4 | `bundle.sh` wrote actool's partial Info.plist and never used it. Now it stops when the names differ. |
| 5 | The SVG comment named the deleted `scripts/make-icon.swift`. |
| 6 | Long doc sentences, and the README's `make verify` list missed the icon check. |

## Phase 7 code review: size cycling (2026-11-18)

`/code-review high` on `b537792..7f9b5eb`. All 9 findings are fixed in one commit (the fixes share files).

| # | Finding |
|---|---|
| 1 | A skipped action (Next Display with one display) still saved a restore frame, so Restore then moved the window instead of beeping. |
| 2 | Fixed-size windows cycled: only their position changed, so a repeat slid them sideways. |
| 3 | The repeat check needed exact frames; an app that rounds by a point never got past ½. |
| 4 | A refused write still counted as a press. |
| 5 | The README's call list missed `AXIsProcessTrustedWithOptions`, and the fallback read the role of another app's element before the process check. |
| 6 | Cycle sizes as floats, with a fuzzy match for the log label. Now `CycleSize`. |
| 7 | `ActionReport.layout`'s comment did not match its use. |
| 8 | `LayoutEngine.calculate` was a test-only wrapper, and PLAN described the old API. |
| 9 | Two README sentences were too long. |

## Phase 6 code review (2026-11-18)

`/code-review high` on `684e265..bf0a47c`. All 10 findings are fixed in one commit (the fixes share files).

| # | Finding |
|---|---|
| 1 | The 2 s refresh kept running after the settings window closed. |
| 2 | Layout changes were logged only when editing ended, which the macOS stepper and the keyboard may never report. |
| 3 | A layout line was written without a change. |
| 4 | A second poll of the Accessibility state on top of `AXPermission`'s. |
| 5 | A login-item error stayed after the problem was gone. |
| 6 | The General page redrew every 2 s without a change. |
| 7 | Default values were written three times. |
| 8 | Each setting wrote both `UserDefaults` keys. |
| 9 | The README used three terms for the Accessibility permission. |
| 10 | The store's name differed from PLAN and DECISIONS. |

## Phase 5 code review (2026-11-18)

`/code-review high` on `1de9f06..78cddae`. All 9 findings are fixed in one commit (the fixes share files).

| # | Finding |
|---|---|
| 1 | Any size off by more than 1 pt caused both retries, so Terminal's grid rounding retried on every display move. Now: only a size limited by the old display. |
| 2 | A window macOS shifted during the move was never written again. |
| 3 | A Restore frame on no screen counted as a display move (`screenContaining` falls back to the first screen). |
| 4 | The 25 ms wait blocked the main thread. Now a main-queue timer. |
| 5 | A retry that timed out dropped the frame already read. |
| 6 | Three copies of the 1 pt tolerance. Now `Tolerance.frame`. |
| 7 | `isResizable` was read on every write. |
| 8 | A test compared a constant with its own literal. |
| 9 | `setFrame`'s comment did not mention the retry. |

`/ultrareview` before Phase 6 is dropped (the user's choice). The user may run it once the whole project is done.

## Phase 4 code review (2026-11-18)

`/code-review high` on `aef99d7..30578da`. All 9 findings are fixed in one commit (the fixes share files).

| # | Finding |
|---|---|
| 1 | Two owners of `KeyboardShortcuts.isEnabled`: closing the menu while recording turned the hotkeys back on. Now `HotkeyGate`. |
| 2 | `KeyCharacter` passed the dead-key bit number, not the mask, so ´ and ¨ showed as "Key 24". Clip has the same bug. |
| 3 | Recording listened for any window resigning key, and did not stop when Kakel stopped being active. |
| 4 | Two snapshots in one second overwrote each other. |
| 5 | Key-code constants lived in three places. |
| 6 | The scroller setter walked the whole window on every SwiftUI update. |
| 7 | The duplicate warning text and the modifier conversion were untested logic in the app. Now in `KakelCore` with tests. |
| 8 | Each row read and decoded its shortcut twice per update. |
| 9 | The split view controller cast to concrete hosting types to set `sizingOptions`. |

## Phase 4: design choices (2026-11-18)

- Default shortcuts are the author's own Rectangle shortcuts (DECISIONS section 3). Top Half, Bottom Half, Almost Maximize, Center and Restore start without a shortcut.
- The user kept the key rules (D23): the recorder refuses shortcuts with no ⌘ or ⌃ (except F-keys), standard ⌘ shortcuts, duplicates between Kakel actions, and shortcuts macOS already uses (`Shortcut.isTakenBySystem`).
- Kakel's own `ShortcutRecorder` (D20), adapted from Clip. Click the field, press the keys. Escape or Delete without modifiers cancels. While recording, all hotkeys are off. The × button removes a shortcut.
- Shortcut text comes from `KakelCore.ShortcutFormat` plus the current keyboard layout (`UCKeyTranslate`), never from KeyboardShortcuts.
- Hotkeys are bound once Kakel is trusted. While the menu is open, all hotkeys are off (`KeyboardShortcuts.isEnabled`), so a key pressed then does not fire after the menu closes (R8).
- The menu items are made once and follow shortcut changes. A duplicate shows a warning line, for example "Left Half and Maximize share a shortcut".
- New log lines: `leftHalf shortcut set: key 126 modifiers ⌃⌥`, `center shortcut cleared`, `all shortcuts reset to defaults`.
- Window snapshots (D27) were built, then removed: see "Surprises".

## Phase 3: design choices (2026-11-18)

- **Typed log (Phase 0 review finding 9, fixed).** `Log.write` takes only a `LogEvent`. Events have typed fields: action, frames, states, `AXError` codes, and `LogToken`s for bundle ID, version and build. A `LogToken` allows only letters, digits, `.`, `-` and `_`, so a window title becomes `unknown`.
- **Action log line**, all frames in Accessibility coordinates (y down): `leftHalf app com.apple.finder visible 0,38 1512x944 current … calculated … resulting … match`. `MISMATCH` when an edge is more than 1 pt off; `clamped` when Kakel moved the window back onto the screen.
- A skipped action beeps and logs the reason, for example `skipped: no window`.
- The system-wide fallback (D5, step 4) is used only when its window belongs to the front app.
- Actions are disabled in the menu while Kakel lacks the permission.
- Restore already works from the menu, with `RestoreHistory` keyed by `AXUIElement` and frames in Accessibility coordinates. Phase 5 tests it in 5 apps and adds the cross-display retry (D6).
- Clamp uses the display the window was meant for, so a display move clamps to the new display. It ignores overflow up to 1 pt.
- Restore does not clamp. It puts the window back exactly where it was (D13).
- A hung app: Kakel sets one 1 s timeout for all Accessibility calls and stops at the first call that times out. The log says `skipped: app not responding`.
- An unreadable read-back is logged as `resulting unreadable MISMATCH`.

## Phase 3 code review (2026-11-18)

`/code-review high` on `4b3dd20..5b7f52b`. All 10 findings are fixed in `6107168` (the fixes share files, so one commit lists them all).

| # | Finding |
|---|---|
| 1 | Restore went through the clamp, so a window that hung off the screen did not go back to its place. |
| 2 | A hung app could block Kakel for many seconds: the 1 s timeout applied to each of about 10 calls. |
| 3 | An unreadable read-back fell back to the target frame, so the log said `match`. |
| 4 | Bundle ID, version and build were free `String`s in `LogEvent`. |
| 5 | The clamp check had no tolerance, so 0.5 pt of rounding caused a second write. |
| 6 | Enhanced UI went off and on twice in an action that needed a clamp. |
| 7 | Timeouts were set per element, and the global one only by side effect. |
| 8 | No screen was logged as "window frame unreadable". |
| 9 | `LogEventTests.swift` held three test types. |
| 10 | `Log.write` made a new `os.Logger` for each event. |

## Phase 2 code review (2026-11-18)

`/code-review high` on `9a14d02..26612cf`. All 8 findings are fixed.

| # | Finding | Fix |
|---|---|---|
| 1 | Polling stopped at the grant, so a removed permission went unnoticed until the menu opened. | `d2b1731`: checks every 5 s while trusted |
| 2 | The `onChange` comment said it skips the launch state. It does not. | `d2b1731` |
| 3 | An open menu kept the warning after the grant. | `c2c7b57`: the menu refreshes on each change |
| 4 | `onChange` had no listener. | `c2c7b57` |
| 5 | `start()` started the timer a second time. | `d2b1731` |
| 6 | Two closures carried the same fact. | `c2c7b57`: one `permissionMissing` closure |
| 7 | `autoenablesItems` was set on each rebuild, and `init` built a menu that was thrown away. | `c2c7b57` |
| 8 | "Current status" was two phases stale. | this commit |

## Phase 1 code review (2026-11-18)

`/code-review high` on `55fcc0f..e94516a`. All 10 findings are fixed.

| # | Finding | Fix |
|---|---|---|
| 1 | `RestoreHistory` required `Sendable` keys, so `AXUIElement` would not compile in Phase 3. | `e8f1cb2` |
| 2 | A gap larger than half the window gave an infinite frame. | `701ae0f` |
| 3 | Clamp pushed the title bar of an oversize window above the menu bar. | `aecd0c9` |
| 4 | The KakelCore import check missed attributes, import kinds and Carbon. | `a1a688b` |
| 5 | A `default:` branch let a new action compile and maximize the window. | `6f611ca` |
| 6 | `LayoutSettings` used any value, so ratio 0 gave a 0×0 window. | `26b83e9` |
| 7 | Restore history grew for as long as Kakel ran. | `64563a5` |
| 8 | Two files held more than one main type. | `10d6d48` |
| 9 | Some test names stated code facts, not user outcomes. | `a1af63e` |
| 10 | Dead API: `KeyCode.f5`, internal `snapRect`, a repeated orientation check. | `6f611ca`, `10d6d48` |

## Surprises

- **Settings crashed with snapshots on (Phase 4, 2026-11-18).** Opening Settings in the release build aborted 0.6 s later: `swift_task_dealloc` → "freed pointer was not the last allocation", inside the specialized `Task.sleep(for:)` called from `WindowSnapshot.capture`. The debug build did not crash. With `debugSnapshots` off it did not crash (tested by the user). Crash report: `build/crash.ips` (git-ignored). A standalone test with the same code did not crash, so it looks like a compiler or runtime bug in this specialization. **Fix:** `WindowSnapshot` waits with `DispatchQueue.main.asyncAfter`. Kakel has no other `Task.sleep`; the one in KeyboardShortcuts serves `repeatingKeyDownEvents`, which Kakel does not use. **Rule:** avoid `Task.sleep` in Kakel.
- **Full-screen windows cannot be moved (Phase 5).** A window in macOS full screen (its own Space) refuses every write with `AXError -25200` (`kAXErrorFailure`). Kakel logs the errors and `MISMATCH`, and moves nothing. Expected. Since this test, Kakel does not clamp after a refused write, so the log no longer says `clamped` for such a window.
- **Window snapshots came out blank (Phase 4, R20).** `cacheDisplay` drew the title bar only: the glass sidebar never draws, and the SwiftUI page drew only sometimes. Standalone tests: `cacheDisplay` showed the page in some runs and not in others; `CALayer.render` and SwiftUI's `ImageRenderer` were no better. **Decision (the user):** remove snapshots (D27). The user sends a screenshot when a page needs a visual check. They can come back if development needs them.

- **SwiftPM inside the sandbox (R16).** `swift package resolve` without `--disable-sandbox` fails with `sandbox-exec: sandbox_apply: Operation not permitted`. With the flag it works.
- **`pgrep` inside the sandbox** sees no other processes. The `make install` wait loop works only outside the sandbox, where the user runs it.
- **`local.mk` fingerprint (2026-11-18).** The SHA-1 in `local.mk` is not in `security find-identity -v -p codesigning`. `codesign` says "no identity found". The keychain has one valid identity.

## Open questions ("to test")

### R18: SwiftPM and GitHub inside nono (Phase 0)
**Answered.** `swift package resolve --disable-sandbox` resolves KeyboardShortcuts 3.1.0 inside the sandbox. `Package.resolved` lists one pin.

### R19: can nono limit `open` to Kakel? (Phase A)
**Answered: no.** Seatbelt `lsopen` takes no path filter. With unfiltered `lsopen`, a symlink at `build/Kakel.app` launched another app. The profile has no `open` grant. The user runs `make run` and `make install`.

### R17: KeyboardShortcuts resource bundle (Phase 0)
**Decided (the user, 2026-11-18): option A.** Kakel ships without the bundle. Phase 4 adds Kakel's own recorder, adapted from Clip. `verify.sh` check 7 fails on `RecorderCocoa`, `Recorder(`, `.shortcutValidation` and `.description`. Grep cannot catch `"\(shortcut)"`; CLAUDE.md forbids it. Rejected: B, an Xcode project (against D19); C, the `.build` fallback (works only on this Mac until a clean).

Findings that led to the decision: The generated accessor (`.build/release/KeyboardShortcuts.build/DerivedSources/resource_bundle_accessor.swift`) looks in two places:
1. `Bundle.main.bundleURL/KeyboardShortcuts_KeyboardShortcuts.bundle`: the `.app` root.
2. An absolute path in `.build`, compiled into the binary.

Neither works for an installed, signed app:
- The `.app` root cannot be signed. A folder there, or a symlink to `Contents/Resources`, makes `codesign` fail: "unsealed contents present in the bundle root". Tested 2026-11-18.
- The `.build` path works only on this Mac, and only until `swift package clean`.

Only two code paths read the bundle: the shortcut recorder (`RecorderCocoa`, and the SwiftUI `Recorder` that wraps it), and the name of the Space key (`Shortcut` description). Hotkeys, storage, `onKeyDown`, `resetAll` and `NSMenuItem.setShortcut(for:)` do not.

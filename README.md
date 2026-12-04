# Kakel

Kakel moves and resizes the front window with keyboard shortcuts, like Rectangle. It lives in the menu bar, needs only the Accessibility permission, and has no network code.

Kakel works on macOS 26 or higher.

Kakel is a personal project. You may read the code and use it for inspiration. You may also build Kakel for your own Mac. A compiled version is not meant to be distributed, and there is no download.

* [Features](#features)
* [Install](#install)
* [Usage](#usage)
  * [Shortcuts](#shortcuts)
  * [Settings](#settings)
* [Privacy and security](#privacy-and-security)
* [FAQ](#faq)
  * [Why does Kakel need the Accessibility permission?](#why-does-kakel-need-the-accessibility-permission)
  * [A shortcut does nothing.](#a-shortcut-does-nothing)
  * [Kakel asks for the Accessibility permission again after I rebuilt it.](#kakel-asks-for-the-accessibility-permission-again-after-i-rebuilt-it)
  * [A window does not move.](#a-window-does-not-move)
  * [Where is the log?](#where-is-the-log)
* [Motivation](#motivation)
* [Credits](#credits)
* [License](#license)

## Features

* 19 window actions: halves, corners, thirds, two thirds, Maximize, Almost Maximize, Center, Restore, Next and Previous Display
* Press a shortcut again to cycle sizes, as in Rectangle
* Global shortcuts you can change
* Works across displays, also when they sit at different heights
* Gaps between windows
* Launch at login
* Native UI
* One permission, no network access

## Install

Kakel has no download. You build it from source on your own Mac.

### Requirements

* macOS 26 or higher
* Xcode 26 (the full app, not only the command line tools). `make app` uses Xcode's `actool` to compile the app icon.
* An Apple ID, added to Xcode. A free account is enough.
* An Apple Development certificate in your keychain. Kakel needs a real certificate, so macOS keeps the Accessibility permission when you rebuild.
* Git and `make`. Both come with Xcode.

### Steps

1. Download the code:
   ```sh
   git clone https://github.com/anderssonalbert/kakel.git
   cd kakel
   ```
2. In Xcode, open Settings → Accounts and add your Apple ID. Then choose Manage Certificates → + → Apple Development.
3. Find your signing identity:
   ```sh
   security find-identity -v -p codesigning
   ```
4. Create a file `local.mk` with your certificate's SHA-1 fingerprint (the 40-character hex string from step 3). Git ignores this file.
   ```make
   SIGN_IDENTITY = <SHA-1 fingerprint>
   ```
5. Build Kakel, sign it, copy it to `~/Applications` and open it:
   ```sh
   make install
   ```
   The first build downloads KeyboardShortcuts from GitHub.
6. macOS asks for the Accessibility permission. Open System Settings → Privacy & Security → Accessibility and turn on Kakel. The menu shows a warning until you do.

`make test` runs the unit tests. `make verify` checks the signature, entitlements, dependencies, source rules and app icon. `make logs` shows Kakel's log.

## Usage

Press a shortcut, or click the Kakel icon in the menu bar and choose an action. Kakel moves the front window of the app you work in.

### Shortcuts

| Action | Shortcut |
|---|---|
| Left Half / Right Half | <kbd>⌃</kbd> <kbd>⌥</kbd> <kbd>↑</kbd> / <kbd>⌃</kbd> <kbd>⌥</kbd> <kbd>↓</kbd> |
| Top Left / Top Right | <kbd>⌃</kbd> <kbd>⌥</kbd> <kbd>U</kbd> / <kbd>⌃</kbd> <kbd>⌥</kbd> <kbd>I</kbd> |
| Bottom Left / Bottom Right | <kbd>⌃</kbd> <kbd>⌥</kbd> <kbd>J</kbd> / <kbd>⌃</kbd> <kbd>⌥</kbd> <kbd>K</kbd> |
| First Third | <kbd>⌃</kbd> <kbd>⌥</kbd> <kbd>←</kbd> |
| Center Third | <kbd>⌃</kbd> <kbd>⌥</kbd> <kbd>F</kbd> |
| Last Third | <kbd>⌃</kbd> <kbd>⌥</kbd> <kbd>G</kbd> |
| First Two Thirds | <kbd>⌃</kbd> <kbd>⌥</kbd> <kbd>E</kbd> |
| Last Two Thirds | <kbd>⌃</kbd> <kbd>⌥</kbd> <kbd>→</kbd> |
| Maximize | <kbd>⌃</kbd> <kbd>⌥</kbd> <kbd>↩</kbd> |
| Next Display / Previous Display | <kbd>⌃</kbd> <kbd>⌥</kbd> <kbd>⌘</kbd> <kbd>→</kbd> / <kbd>⌃</kbd> <kbd>⌥</kbd> <kbd>⌘</kbd> <kbd>←</kbd> |
| Top Half, Bottom Half, Almost Maximize, Center, Restore | none; record one in Settings |

On a portrait display, the thirds run from top to bottom.

Press the same shortcut again to cycle:

* **Halves:** ½, then ⅔, then ⅓, then back to ½.
* **Corners:** the width cycles the same way. The height stays half.
* **First Third:** center third, then last third, then back. **Last Third** goes the other way.
* **First Two Thirds** and **Last Two Thirds:** switch to the other side.

A window you move by hand, or with Restore, starts over at the first size. A window that cannot be resized, such as Calculator, does not cycle.

Restore puts the window back where it was before the first Kakel action. Kakel forgets this when it quits.

### Settings

Choose _Settings…_ in the menu.

* **General:** launch at login, and the Accessibility permission.
* **Shortcuts:** click a shortcut, then press the new keys. Escape cancels. Kakel refuses a shortcut that another action uses, one that macOS uses, one without <kbd>⌘</kbd> or <kbd>⌃</kbd> (F-keys are fine), and standard ones such as <kbd>⌘</kbd> <kbd>C</kbd>. _Restore Defaults_ brings back the table above.
* **Layout:** the gap between windows (0 to 30 pt), and the size of Almost Maximize (50 to 100 %).
* **About:** version and credits.

## Privacy and security

Kakel needs only the Accessibility permission. It reads and sets the position and size of the front window, and nothing else. It does not monitor input, send key presses, or record the screen.

Kakel has no network code. It uses public macOS APIs only. Its one package is [KeyboardShortcuts](https://github.com/sindresorhus/KeyboardShortcuts), pinned to version 3.1.0.

The log holds actions, app bundle IDs, window frames and error codes. It never holds window titles or other content from other apps.

Kakel is signed with your Apple Development certificate, with the hardened runtime and no entitlements. `make verify` checks this.

## FAQ

### Why does Kakel need the Accessibility permission?

macOS blocks an app from reading or changing another app's windows unless it has the Accessibility permission. Kakel uses the permission only when you press a shortcut or choose an action. It then works on the app in front. It makes exactly these Accessibility calls:

1. **Find the front window.**
   * Read the app's focused window (`AXFocusedWindow`).
   * If there is none, read the app's first window (`AXWindows`).
   * If that fails too, ask macOS which element has focus (`AXFocusedUIElement`). Check that it belongs to the front app (`AXUIElementGetPid`). Only then read its role (`AXRole`) and its window (`AXWindow`).
2. **Check the window.**
   * Read its role (`AXRole`). Kakel skips sheets, such as a Save dialog.
   * Ask whether its size can change (`AXSize` settable). Kakel moves a fixed-size window, such as Calculator, without resizing it.
3. **Read where it is:** its position (`AXPosition`) and size (`AXSize`).
4. **Move it.** Write its size, then its position, then its size again. Then read the frame back, to check it and to log it.
5. **Turn off Enhanced UI during the move.**
   * Read the app's `AXEnhancedUserInterface`. Apps with it on move slowly or ignore the move.
   * If it is on, turn it off for the move, and back on after it.
   * Chromium browsers keep it off, unless VoiceOver or Switch Control is on.

Kakel also makes these calls about itself:

* At launch, `AXIsProcessTrustedWithOptions` asks macOS to show its permission prompt, when Kakel does not have the permission yet.
* `AXIsProcessTrusted` checks the permission: every 0.5 s while Kakel waits for it, then every 5 s.
* `AXUIElementSetMessagingTimeout` limits each call to 1 s. An app that hangs cannot freeze Kakel.

Kakel does not read window titles, text or any other content of other apps. It does not send key presses or clicks. It does not watch your keyboard. The global shortcuts do not need the permission. KeyboardShortcuts registers them with Carbon's `RegisterEventHotKey`, which any app may use.

### A shortcut does nothing.

1. Check that the menu shows no warning. If it says "Kakel needs Accessibility access", turn on Kakel in System Settings → Privacy & Security → Accessibility.
2. Check that another app does not use the same shortcut. Quit Rectangle and other window managers.
3. Check the shortcut in Settings → Shortcuts.

### Kakel asks for the Accessibility permission again after I rebuilt it.

macOS ties the permission to the app's signature. Without `local.mk`, Kakel is signed ad hoc, and every build counts as a new app. Create `local.mk` as described in [Install](#install).

### A window does not move.

Some windows cannot be moved:
* A window in full screen (its own Space).
* A sheet, such as a Save dialog. Kakel skips it and beeps.

Some windows cannot be resized, for example Calculator. Kakel moves them without changing the size.

### Where is the log?

`~/Library/Logs/Kakel/kakel.log`, or run `make logs`. Each action writes one line, with the calculated and the resulting frame.

## Motivation

I used Rectangle and wanted the same keyboard core in a smaller app: a few actions, one permission, no network code and nothing I do not use. Kakel is that version, built for one Mac.

A Claude Code agent wrote the code. [docs/DECISIONS.md](docs/DECISIONS.md) explains each design choice.

## Credits

Kakel's window layout math is ported from [Rectangle](https://github.com/rxhanson/Rectangle) by Ryan Hanson (MIT License). See [NOTICE.md](NOTICE.md).

Shortcuts use [KeyboardShortcuts](https://github.com/sindresorhus/KeyboardShortcuts) by Sindre Sorhus (MIT License).

The build scripts and the settings window come from Clip, the author's clipboard manager.

## License

[MIT](./LICENSE). Rectangle's MIT notice is in [NOTICE.md](NOTICE.md).

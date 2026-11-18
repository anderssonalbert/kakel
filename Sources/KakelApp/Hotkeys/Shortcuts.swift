import AppKit
import KakelCore
import KeyboardShortcuts

/// Kakel's global shortcuts, stored and registered by KeyboardShortcuts (D3).
///
/// One `KeyboardShortcuts.Name` per action, named by the action's raw value, with
/// the action's default as the initial shortcut. Kakel converts between
/// KeyboardShortcuts' `Shortcut` and `KakelCore.KeyCombo` with Carbon values.
enum Shortcuts {
    /// Created once. Creating a name stores its initial shortcut on first launch.
    static let names: [WindowAction: KeyboardShortcuts.Name] = Dictionary(
        uniqueKeysWithValues: WindowAction.allCases.map { action in
            (action, KeyboardShortcuts.Name(action.rawValue, initial: action.defaultShortcut.map(shortcut)))
        })

    static func name(_ action: WindowAction) -> KeyboardShortcuts.Name {
        names[action]!
    }

    /// The current shortcut of each action that has one.
    static var assigned: [WindowAction: KeyCombo] {
        var result: [WindowAction: KeyCombo] = [:]
        for action in WindowAction.allCases {
            if let shortcut = KeyboardShortcuts.getShortcut(for: name(action)) {
                result[action] = combo(shortcut)
            }
        }
        return result
    }

    static func current(_ action: WindowAction) -> KeyCombo? {
        KeyboardShortcuts.getShortcut(for: name(action)).map(combo)
    }

    /// `nil` clears the shortcut.
    static func set(_ combo: KeyCombo?, for action: WindowAction) {
        KeyboardShortcuts.setShortcut(combo.map(shortcut), for: name(action))
        Log.write(.shortcutChanged(action, combo))
    }

    /// Puts every action back to its default shortcut.
    static func resetAll() {
        KeyboardShortcuts.reset(Array(names.values))
        Log.write(.shortcutsReset)
    }

    /// Runs `handler` when an action's shortcut is pressed. Call once, after Kakel
    /// has the Accessibility permission (DECISIONS section 4).
    static func bind(_ handler: @escaping (WindowAction) -> Void) {
        for action in WindowAction.allCases {
            KeyboardShortcuts.onKeyDown(for: name(action)) { handler(action) }
        }
    }

    /// True when macOS already uses the shortcut, for example for Spotlight.
    static func isTakenBySystem(_ combo: KeyCombo) -> Bool {
        shortcut(combo).isTakenBySystem
    }

    nonisolated static func shortcut(_ combo: KeyCombo) -> KeyboardShortcuts.Shortcut {
        KeyboardShortcuts.Shortcut(KeyboardShortcuts.Key(rawValue: Int(combo.keyCode)),
                                   modifiers: modifierFlags(combo.modifiers))
    }

    nonisolated static func combo(_ shortcut: KeyboardShortcuts.Shortcut) -> KeyCombo {
        KeyCombo(keyCode: UInt32(shortcut.carbonKeyCode), modifiers: UInt32(shortcut.carbonModifiers))
    }

    nonisolated static func modifierFlags(_ carbon: UInt32) -> NSEvent.ModifierFlags {
        var flags: NSEvent.ModifierFlags = []
        if carbon & KeyModifier.command != 0 { flags.insert(.command) }
        if carbon & KeyModifier.shift != 0 { flags.insert(.shift) }
        if carbon & KeyModifier.option != 0 { flags.insert(.option) }
        if carbon & KeyModifier.control != 0 { flags.insert(.control) }
        return flags
    }

    nonisolated static func carbonModifiers(_ flags: NSEvent.ModifierFlags) -> UInt32 {
        var mask: UInt32 = 0
        if flags.contains(.command) { mask |= KeyModifier.command }
        if flags.contains(.shift) { mask |= KeyModifier.shift }
        if flags.contains(.option) { mask |= KeyModifier.option }
        if flags.contains(.control) { mask |= KeyModifier.control }
        return mask
    }

    /// The display text, for example "⌃⌥U", with the letter from the current layout.
    static func text(_ combo: KeyCombo) -> String {
        ShortcutFormat.text(combo, character: KeyCharacter.character(for: combo.keyCode))
    }
}

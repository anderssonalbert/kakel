// Ported from Clip (the author's app), Sources/ClipCore/HotKeyRules.swift (`HotKeyFormat`).

/// The display text of a shortcut, for example "⌃⌥↑" (D20).
///
/// Kakel formats shortcuts itself. KeyboardShortcuts' own text
/// (the `description` of its `Shortcut`) reads a resource bundle Kakel does not ship.
public enum ShortcutFormat {
    /// The full text. `character` is what the key types on the current keyboard
    /// layout; the app looks it up. Keys that type nothing use a fixed name.
    public static func text(_ combo: KeyCombo, character: String?) -> String {
        let key = specialKeyName(combo.keyCode) ?? character?.uppercased() ?? "Key \(combo.keyCode)"
        return modifierSymbols(combo.modifiers) + key
    }

    /// Modifier symbols in the order macOS uses: ⌃⌥⇧⌘.
    public static func modifierSymbols(_ modifiers: UInt32) -> String {
        var symbols = ""
        if modifiers & KeyModifier.control != 0 { symbols += "⌃" }
        if modifiers & KeyModifier.option != 0 { symbols += "⌥" }
        if modifiers & KeyModifier.shift != 0 { symbols += "⇧" }
        if modifiers & KeyModifier.command != 0 { symbols += "⌘" }
        return symbols
    }

    /// Names for keys that do not type a character.
    public static func specialKeyName(_ keyCode: UInt32) -> String? {
        let names: [UInt32: String] = [
            122: "F1", 120: "F2", 99: "F3", 118: "F4", 96: "F5", 97: "F6", 98: "F7",
            100: "F8", 101: "F9", 109: "F10", 103: "F11", 111: "F12", 105: "F13",
            107: "F14", 113: "F15", 106: "F16", 64: "F17", 79: "F18", 80: "F19", 90: "F20",
            49: "Space", 48: "⇥", 36: "↩", 76: "⌤", 53: "⎋", 51: "⌫", 117: "⌦",
            123: "←", 124: "→", 125: "↓", 126: "↑",
            115: "↖", 119: "↘", 116: "⇞", 121: "⇟",
        ]
        return names[keyCode]
    }
}

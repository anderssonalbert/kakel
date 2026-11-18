// Key rules ported from Clip (the author's app), Sources/ClipCore/HotKeyRules.swift.

/// Checks shortcuts before Kakel saves them (DECISIONS D23).
///
/// KeyboardShortcuts checks the system and the app menu, but not duplicates
/// between Kakel's own actions.
public enum ShortcutRules {
    /// Modifier keys (⌘, ⇧, ⇪, ⌥, ⌃, right-hand variants, fn).
    static let modifierKeys: Set<UInt32> = [54, 55, 56, 57, 58, 59, 60, 61, 62, 63]

    /// ⌘ + these keys are standard app shortcuts. Taking them globally would break every app.
    static let reservedCommandKeys: [UInt32: String] = [
        0: "⌘A", 1: "⌘S", 3: "⌘F", 4: "⌘H", 6: "⌘Z", 7: "⌘X", 8: "⌘C", 9: "⌘V",
        12: "⌘Q", 13: "⌘W", 15: "⌘R", 17: "⌘T", 31: "⌘O", 35: "⌘P", 43: "⌘,",
        45: "⌘N", 46: "⌘M", 47: "⌘.", 48: "⌘⇥", 49: "⌘Space",
    ]

    /// The key rules alone. `nil` when the shortcut can be used.
    public static func keyProblem(_ combo: KeyCombo) -> ShortcutProblem? {
        let modifiers = combo.modifiers & KeyModifier.all
        if combo.keyCode > 127 || modifierKeys.contains(combo.keyCode) {
            return .unsupportedKey
        }
        if KeyCode.functionKeys[combo.keyCode] != nil {
            return nil
        }
        if modifiers & (KeyModifier.command | KeyModifier.control) == 0 {
            return modifiers == 0 ? .noModifier : .optionOrShiftOnly
        }
        if modifiers == KeyModifier.command, let name = reservedCommandKeys[combo.keyCode] {
            return .reserved(name)
        }
        return nil
    }

    /// The check for the recorder: key rules first, then duplicates.
    /// `assigned` holds the current shortcut of each action.
    public static func problem(_ combo: KeyCombo, for action: WindowAction,
                               assigned: [WindowAction: KeyCombo]) -> ShortcutProblem? {
        if let problem = keyProblem(combo) {
            return problem
        }
        let normalized = normalize(combo)
        let other = WindowAction.allCases.first { candidate in
            candidate != action && assigned[candidate].map(normalize) == normalized
        }
        return other.map { .usedBy($0) }
    }

    /// Groups of two or more actions that share one shortcut, in `WindowAction` order.
    /// The menu shows a warning line for each group.
    public static func duplicates(in assigned: [WindowAction: KeyCombo]) -> [[WindowAction]] {
        var groups: [KeyCombo: [WindowAction]] = [:]
        var order: [KeyCombo] = []
        for action in WindowAction.allCases {
            guard let combo = assigned[action].map(normalize) else { continue }
            if groups[combo] == nil {
                order.append(combo)
            }
            groups[combo, default: []].append(action)
        }
        return order.compactMap { groups[$0] }.filter { $0.count > 1 }
    }

    /// The menu's warning line for one group from `duplicates(in:)`,
    /// for example "Left Half and Maximize share a shortcut".
    public static func warning(for group: [WindowAction]) -> String {
        let titles = group.map(\.title)
        guard titles.count > 1 else { return "\(titles.first ?? "") has a duplicate shortcut" }
        let list = titles.dropLast().joined(separator: ", ") + " and " + titles.last!
        return "\(list) share a shortcut"
    }

    /// Ignores modifier bits other than ⌘⇧⌥⌃, such as Caps Lock.
    private static func normalize(_ combo: KeyCombo) -> KeyCombo {
        KeyCombo(keyCode: combo.keyCode, modifiers: combo.modifiers & KeyModifier.all)
    }
}

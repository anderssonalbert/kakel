/// Why a shortcut cannot be used. The message is shown in settings.
public enum ShortcutProblem: Sendable, Equatable {
    /// No modifier at all. It would block normal typing of that key.
    case noModifier
    /// Only ⌥ and/or ⇧. These type characters (⌥C is "ç").
    case optionOrShiftOnly
    /// A shortcut most apps use, such as ⌘C.
    case reserved(String)
    /// A modifier key on its own, or a key code outside the keyboard range.
    case unsupportedKey
    /// Another Kakel action has this shortcut.
    case usedBy(WindowAction)

    public var message: String {
        switch self {
        case .noModifier:
            "Add ⌘ or ⌃. A key on its own would stop you from typing it."
        case .optionOrShiftOnly:
            "Add ⌘ or ⌃. Shortcuts with only ⌥ or ⇧ type characters."
        case .reserved(let name):
            "\(name) is used by most apps. Choose another shortcut."
        case .unsupportedKey:
            "This key cannot be used in a shortcut."
        case .usedBy(let action):
            "\(action.title) already uses this shortcut."
        }
    }
}

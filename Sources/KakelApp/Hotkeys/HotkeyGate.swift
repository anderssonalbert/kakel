import KeyboardShortcuts

/// The one owner of `KeyboardShortcuts.isEnabled` (review finding, Phase 4).
///
/// Hotkeys are off while the menu is open (R8) and while a shortcut is being
/// recorded. Each place sets only its own reason; the gate turns hotkeys back on
/// when no reason is left.
enum HotkeyGate {
    private static var menuOpen = false
    private static var recording = false

    static func setMenuOpen(_ open: Bool) {
        menuOpen = open
        apply()
    }

    static func setRecording(_ active: Bool) {
        recording = active
        apply()
    }

    private static func apply() {
        KeyboardShortcuts.isEnabled = !(menuOpen || recording)
    }
}

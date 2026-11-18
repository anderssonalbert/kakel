/// A keyboard shortcut as Carbon values, so `KakelCore` needs no AppKit or Carbon.
/// The app converts it to and from `KeyboardShortcuts.Shortcut`
/// (`carbonKeyCode`, `carbonModifiers`).
public struct KeyCombo: Sendable, Hashable {
    /// Carbon virtual key code (`kVK_*`).
    public var keyCode: UInt32
    /// Carbon modifier mask, see `KeyModifier`.
    public var modifiers: UInt32

    public init(keyCode: UInt32, modifiers: UInt32) {
        self.keyCode = keyCode
        self.modifiers = modifiers
    }
}

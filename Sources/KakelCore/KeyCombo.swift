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

/// Carbon modifier masks (Events.h), as plain numbers.
public enum KeyModifier {
    public static let command: UInt32 = 256
    public static let shift: UInt32 = 512
    public static let option: UInt32 = 2048
    public static let control: UInt32 = 4096
    public static let all: UInt32 = command | shift | option | control
}

/// Carbon virtual key codes that Kakel's default shortcuts use (Events.h).
public enum KeyCode {
    public static let a: UInt32 = 0
    public static let c: UInt32 = 8
    public static let d: UInt32 = 2
    public static let e: UInt32 = 14
    public static let f: UInt32 = 3
    public static let g: UInt32 = 5
    public static let i: UInt32 = 34
    public static let j: UInt32 = 38
    public static let k: UInt32 = 40
    public static let t: UInt32 = 17
    public static let u: UInt32 = 32
    public static let returnKey: UInt32 = 36
    /// Backspace (`kVK_Delete`).
    public static let delete: UInt32 = 51
    public static let leftArrow: UInt32 = 123
    public static let rightArrow: UInt32 = 124
    public static let downArrow: UInt32 = 125
    public static let upArrow: UInt32 = 126
    public static let f5: UInt32 = 96
}

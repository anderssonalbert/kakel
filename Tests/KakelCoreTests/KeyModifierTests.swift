import KakelCore
import Testing

/// The keys the user holds while recording are stored as the same shortcut.
struct KeyModifierTests {
    /// `NSEvent.ModifierFlags` raw values (AppKit).
    private let shift: UInt = 1 << 17
    private let control: UInt = 1 << 18
    private let option: UInt = 1 << 19
    private let command: UInt = 1 << 20
    private let capsLock: UInt = 1 << 16
    private let function: UInt = 1 << 23

    @Test("⌃⌥ held while recording is stored as ⌃⌥")
    func controlOption() {
        #expect(KeyModifier.carbon(fromCocoa: control | option) == KeyModifier.control | KeyModifier.option)
    }

    @Test("Caps Lock and Fn are not part of a shortcut")
    func ignoredFlags() {
        #expect(KeyModifier.carbon(fromCocoa: command | capsLock | function) == KeyModifier.command)
    }

    @Test("A stored shortcut converts back to the same keys", arguments: [
        KeyModifier.command, KeyModifier.control | KeyModifier.option,
        KeyModifier.control | KeyModifier.option | KeyModifier.command, KeyModifier.all, UInt32(0),
    ])
    func roundTrip(mask: UInt32) {
        #expect(KeyModifier.carbon(fromCocoa: KeyModifier.cocoa(fromCarbon: mask)) == mask)
    }

    @Test("Each modifier maps to its own AppKit flag")
    func eachFlag() {
        #expect(KeyModifier.cocoa(fromCarbon: KeyModifier.shift) == shift)
        #expect(KeyModifier.cocoa(fromCarbon: KeyModifier.command | KeyModifier.control) == command | control)
    }
}

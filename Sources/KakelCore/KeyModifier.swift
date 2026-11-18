/// Carbon modifier masks (Events.h), as plain numbers.
public enum KeyModifier {
    public static let command: UInt32 = 256
    public static let shift: UInt32 = 512
    public static let option: UInt32 = 2048
    public static let control: UInt32 = 4096
    public static let all: UInt32 = command | shift | option | control

    /// The bits of `NSEvent.ModifierFlags` (AppKit), so the conversion stays pure.
    enum CocoaFlag {
        static let shift: UInt = 1 << 17
        static let control: UInt = 1 << 18
        static let option: UInt = 1 << 19
        static let command: UInt = 1 << 20
    }

    private static let pairs: [(carbon: UInt32, cocoa: UInt)] = [
        (command, CocoaFlag.command), (shift, CocoaFlag.shift),
        (option, CocoaFlag.option), (control, CocoaFlag.control),
    ]

    /// Carbon mask from `NSEvent.ModifierFlags.rawValue`. Other flags (Caps Lock, Fn) are dropped.
    public static func carbon(fromCocoa flags: UInt) -> UInt32 {
        pairs.reduce(0) { mask, pair in flags & pair.cocoa != 0 ? mask | pair.carbon : mask }
    }

    /// `NSEvent.ModifierFlags.rawValue` from a Carbon mask.
    public static func cocoa(fromCarbon mask: UInt32) -> UInt {
        pairs.reduce(0) { flags, pair in mask & pair.carbon != 0 ? flags | pair.cocoa : flags }
    }
}

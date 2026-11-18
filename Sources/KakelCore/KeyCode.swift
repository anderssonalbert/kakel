/// Carbon virtual key codes that Kakel uses (Events.h).
public enum KeyCode {
    public static let e: UInt32 = 14
    public static let f: UInt32 = 3
    public static let g: UInt32 = 5
    public static let i: UInt32 = 34
    public static let j: UInt32 = 38
    public static let k: UInt32 = 40
    public static let u: UInt32 = 32
    public static let returnKey: UInt32 = 36
    /// Backspace (`kVK_Delete`).
    public static let delete: UInt32 = 51
    public static let escape: UInt32 = 53
    public static let leftArrow: UInt32 = 123
    public static let rightArrow: UInt32 = 124
    public static let downArrow: UInt32 = 125
    public static let upArrow: UInt32 = 126

    /// F1 to F20 and their names. These may be used without a modifier (D23).
    public static let functionKeys: [UInt32: String] = [
        122: "F1", 120: "F2", 99: "F3", 118: "F4", 96: "F5", 97: "F6", 98: "F7",
        100: "F8", 101: "F9", 109: "F10", 103: "F11", 111: "F12", 105: "F13",
        107: "F14", 113: "F15", 106: "F16", 64: "F17", 79: "F18", 80: "F19", 90: "F20",
    ]
}

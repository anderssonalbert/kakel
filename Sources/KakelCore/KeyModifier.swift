/// Carbon modifier masks (Events.h), as plain numbers.
public enum KeyModifier {
    public static let command: UInt32 = 256
    public static let shift: UInt32 = 512
    public static let option: UInt32 = 2048
    public static let control: UInt32 = 4096
    public static let all: UInt32 = command | shift | option | control
}

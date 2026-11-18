/// Why an action did nothing. Kakel beeps and logs the reason.
public enum SkipReason: String, Sendable {
    case noFrontApp = "no front app"
    case kakelInFront = "Kakel is the front app"
    case noWindow = "no window"
    case sheet = "front window is a sheet"
    case noFrame = "window frame unreadable"
    case noRestoreFrame = "Kakel never moved this window"
    case noOtherDisplay = "no other display"
}

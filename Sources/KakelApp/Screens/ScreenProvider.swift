import AppKit
import KakelCore

/// The displays as `KakelCore` sees them. Read again for every action, so a
/// display change needs no notification.
enum ScreenProvider {
    static func screens() -> [ScreenInfo] {
        NSScreen.screens.map { ScreenInfo(frame: $0.frame, visibleFrame: $0.visibleFrame) }
    }

    /// The primary display's top edge, for converting coordinates (D8).
    /// Always `screens[0]`, never `NSScreen.main`.
    static var primaryMaxY: CGFloat {
        NSScreen.screens.first?.frame.maxY ?? 0
    }
}

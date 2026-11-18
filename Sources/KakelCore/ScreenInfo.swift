import CoreGraphics

/// One display, in Cocoa coordinates (origin bottom-left of the primary display, y up).
/// The app builds it from `NSScreen.frame` and `NSScreen.visibleFrame`.
public struct ScreenInfo: Sendable, Equatable {
    public var frame: CGRect
    /// The frame without the menu bar and the Dock. Actions fill this area.
    public var visibleFrame: CGRect

    public init(frame: CGRect, visibleFrame: CGRect) {
        self.frame = frame
        self.visibleFrame = visibleFrame
    }
}

import CoreGraphics

/// What one action did, for the log (DECISIONS D25). It has no field for a
/// window title or any other content from the app, so none can be logged.
/// All frames are in Accessibility coordinates (y down), as read from the window.
public struct ActionReport: Sendable, Equatable {
    /// How far a resulting edge may be from the calculated one and still match.
    /// Terminal and some other apps snap to their own grid and differ more.
    public static let tolerance: CGFloat = 1

    public var action: WindowAction
    public var bundleID: LogToken
    public var visibleFrame: CGRect
    public var current: CGRect
    public var calculated: CGRect
    /// The frame read back after the write. `nil` when the app did not answer.
    public var resulting: CGRect?
    /// True when Kakel moved the window back onto the screen after the write.
    public var clamped: Bool
    /// How many times Kakel wrote the frame again after a move to another display (D6).
    public var retries: Int

    public init(action: WindowAction, bundleID: LogToken, visibleFrame: CGRect, current: CGRect,
                calculated: CGRect, resulting: CGRect?, clamped: Bool, retries: Int = 0) {
        self.action = action
        self.bundleID = bundleID
        self.visibleFrame = visibleFrame
        self.current = current
        self.calculated = calculated
        self.resulting = resulting
        self.clamped = clamped
        self.retries = retries
    }

    /// True when every edge of `resulting` is within `tolerance` of `calculated`.
    /// An unreadable result never matches.
    public var matches: Bool {
        guard let resulting else { return false }
        return abs(resulting.minX - calculated.minX) <= Self.tolerance
            && abs(resulting.minY - calculated.minY) <= Self.tolerance
            && abs(resulting.maxX - calculated.maxX) <= Self.tolerance
            && abs(resulting.maxY - calculated.maxY) <= Self.tolerance
    }
}

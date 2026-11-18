import CoreGraphics

/// What one action did, for the log (DECISIONS D25). It has no field for a
/// window title or any other content from the app, so none can be logged.
/// All frames are in Accessibility coordinates (y down), as read from the window.
public struct ActionReport: Sendable, Equatable {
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
    /// The shape a repeat cycled to. `nil` when it is `action` itself (D14).
    public var layout: WindowAction?
    /// The size step of a cycled half or corner. `nil` or `.half` for the normal size.
    public var cycleSize: CycleSize?

    public init(action: WindowAction, bundleID: LogToken, visibleFrame: CGRect, current: CGRect,
                calculated: CGRect, resulting: CGRect?, clamped: Bool, retries: Int = 0,
                layout: WindowAction? = nil, cycleSize: CycleSize? = nil) {
        self.action = action
        self.bundleID = bundleID
        self.visibleFrame = visibleFrame
        self.current = current
        self.calculated = calculated
        self.resulting = resulting
        self.clamped = clamped
        self.retries = retries
        self.layout = layout
        self.cycleSize = cycleSize
    }

    /// True when every edge of `resulting` is within `Tolerance.frame` of `calculated`.
    /// An unreadable result never matches.
    public var matches: Bool {
        guard let resulting else { return false }
        return abs(resulting.minX - calculated.minX) <= Tolerance.frame
            && abs(resulting.minY - calculated.minY) <= Tolerance.frame
            && abs(resulting.maxX - calculated.maxX) <= Tolerance.frame
            && abs(resulting.maxY - calculated.maxY) <= Tolerance.frame
    }
}

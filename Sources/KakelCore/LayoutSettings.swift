import CoreGraphics

/// The user settings that change where actions put a window (DECISIONS D12, section 3).
public struct LayoutSettings: Sendable, Equatable {
    /// Gap in points around snapped windows. 0 means no gap.
    public var gapSize: CGFloat
    /// Size of Almost Maximize as a share of the visible frame, for example 0.9.
    public var almostMaximizeRatio: CGFloat

    public init(gapSize: CGFloat = 0, almostMaximizeRatio: CGFloat = 0.9) {
        self.gapSize = gapSize
        self.almostMaximizeRatio = almostMaximizeRatio
    }

    public static let standard = LayoutSettings()
}

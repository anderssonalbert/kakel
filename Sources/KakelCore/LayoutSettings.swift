import CoreGraphics

/// The user settings that change where actions put a window (DECISIONS D12, section 3).
///
/// Values outside the settings page's range are pulled into it, so a bad value in
/// UserDefaults cannot make a window vanish or leave the screen.
public struct LayoutSettings: Sendable, Equatable {
    public static let gapRange: ClosedRange<CGFloat> = 0...30
    public static let almostMaximizeRange: ClosedRange<CGFloat> = 0.5...1.0

    /// Gap in points around snapped windows, from 0 to 30. 0 means no gap.
    public let gapSize: CGFloat
    /// Size of Almost Maximize as a share of the visible frame, from 0.5 to 1.0.
    public let almostMaximizeRatio: CGFloat

    public init(gapSize: CGFloat = 0, almostMaximizeRatio: CGFloat = 0.9) {
        self.gapSize = Self.limit(gapSize, to: Self.gapRange, fallback: 0)
        self.almostMaximizeRatio = Self.limit(almostMaximizeRatio, to: Self.almostMaximizeRange, fallback: 0.9)
    }

    public static let standard = LayoutSettings()

    private static func limit(_ value: CGFloat, to range: ClosedRange<CGFloat>, fallback: CGFloat) -> CGFloat {
        guard value.isFinite else { return fallback }
        return min(max(value, range.lowerBound), range.upperBound)
    }
}

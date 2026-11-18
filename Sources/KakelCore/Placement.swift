import CoreGraphics

/// Where an action puts a window, and the shape it used.
public struct Placement: Sendable, Equatable {
    /// Cocoa coordinates, with gaps.
    public let rect: CGRect
    /// The shape: the pressed action, or the one a repeat cycled to
    /// (for example `centerThird` after First Third twice).
    public let layout: WindowAction
    /// The size share of a half or corner: ½ normally, ⅔ or ⅓ while cycling.
    public let fraction: CGFloat

    public init(rect: CGRect, layout: WindowAction, fraction: CGFloat = RepeatCycle.sizes[0]) {
        self.rect = rect
        self.layout = layout
        self.fraction = fraction
    }
}

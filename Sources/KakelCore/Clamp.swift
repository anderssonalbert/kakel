// Ported from Rectangle (MIT), Rectangle/WindowMover/BestEffortWindowMover.swift
// (`WindowFrameBounds.constrained`) at commit 8ab33d0. Change: a window larger than the
// screen keeps its top and left edges on screen. See NOTICE.md.

import CoreGraphics

/// Moves a window back onto the screen when it could not shrink to the size
/// Kakel asked for (DECISIONS D6). The size stays the same.
public enum Clamp {
    /// Both rects are in **Accessibility** coordinates (y down), as read back from
    /// the window. Use the flipped `visibleFrame` for `screenFrame`.
    ///
    /// Rectangle's rule: a window past the right edge moves left, leaving one gap.
    /// A window past the bottom edge moves up against it. A window past the top edge
    /// moves down, leaving one gap.
    ///
    /// A window larger than the screen keeps its top and left edges on the screen,
    /// so its title bar can still be grabbed. It then hangs off the right or bottom.
    public static func constrained(_ frame: CGRect, to screenFrame: CGRect, gap: CGFloat) -> CGRect {
        guard !frame.isNull, !frame.isInfinite, !screenFrame.isNull, !screenFrame.isInfinite else {
            return frame
        }
        var result = frame
        if result.minX < screenFrame.minX {
            result.origin.x = screenFrame.minX
        } else if result.maxX > screenFrame.maxX {
            result.origin.x = screenFrame.maxX - result.width - gap
        }

        if result.maxY > screenFrame.maxY {
            result.origin.y = screenFrame.maxY - result.height
        } else if result.minY < screenFrame.minY {
            result.origin.y = screenFrame.minY + gap
        }

        result.origin.x = max(result.origin.x, screenFrame.minX)
        result.origin.y = max(result.origin.y, screenFrame.minY)
        return result
    }

    /// How far a window may stick out before Kakel clamps it. Apps round their
    /// frames, so half a point past the edge is not worth a second write.
    public static let tolerance: CGFloat = 1

    /// The clamped frame, or `nil` when the window is already on the screen
    /// within `tolerance`.
    public static func correction(for frame: CGRect, on screenFrame: CGRect, gap: CGFloat) -> CGRect? {
        let constrained = constrained(frame, to: screenFrame, gap: gap)
        let moved = abs(constrained.minX - frame.minX) > tolerance || abs(constrained.minY - frame.minY) > tolerance
        return moved ? constrained : nil
    }
}

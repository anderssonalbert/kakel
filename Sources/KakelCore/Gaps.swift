// Ported from Rectangle (MIT), Rectangle/WindowCalculation/GapCalculation.swift
// (`applyGaps`) at commit 8ab33d0. See NOTICE.md.

import CoreGraphics

/// Gaps around snapped windows (DECISIONS D12).
public enum Gaps {
    /// Insets `rect` by `gap` on all sides, then gives back half a gap on each
    /// shared edge. Two neighbors then sit one gap apart, and the screen edges
    /// keep a full gap. Cocoa coordinates.
    ///
    /// A gap that would leave no room (twice the gap at least the rect's width or
    /// height) is ignored, and the rect comes back unchanged.
    public static func apply(_ rect: CGRect, sharedEdges: Edges, gap: CGFloat) -> CGRect {
        guard gap > 0, gap.isFinite, gap * 2 < rect.width, gap * 2 < rect.height else { return rect }
        let halfGap = gap / 2
        var result = rect.insetBy(dx: gap, dy: gap)

        if sharedEdges.contains(.left) {
            result.origin.x -= halfGap
            result.size.width += halfGap
        }
        if sharedEdges.contains(.right) {
            result.size.width += halfGap
        }
        if sharedEdges.contains(.bottom) {
            result.origin.y -= halfGap
            result.size.height += halfGap
        }
        if sharedEdges.contains(.top) {
            result.size.height += halfGap
        }
        return result
    }
}

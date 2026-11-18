// Ported from Rectangle (MIT), Rectangle/Managers/WindowManager.swift
// (`crossDisplayRetries`, `settleAcrossDisplays`) at commit 8ab33d0. Changes: Kakel also
// retries when macOS shifted the window, and does not retry a size the app rounded.
// See NOTICE.md.

import CoreGraphics

/// The second and third write when a window moves to another display (DECISIONS D6).
///
/// During the move, macOS can limit the window's size to the display it came from,
/// or shift it. Kakel then writes the frame again at once, and once more after 25 ms.
public enum CrossDisplayRetry {
    /// Seconds to wait before each retry.
    public static let delays: [Double] = [0, 0.025]

    /// Whether to write the frame again.
    ///
    /// - Parameters:
    ///   - target: the frame Kakel asked for.
    ///   - resulting: the frame read back. `nil` when unreadable: no retry.
    ///   - sourceScreen: the display the window came from, or `nil` when it stays on one display.
    ///   - resizable: false for fixed-size windows; only the position is retried.
    public static func needsRetry(target: CGRect, resulting: CGRect?, sourceScreen: ScreenInfo?,
                                  resizable: Bool) -> Bool {
        guard let source = sourceScreen, let resulting else { return false }
        let shifted = abs(resulting.minX - target.minX) > Tolerance.frame
            || abs(resulting.minY - target.minY) > Tolerance.frame
        guard resizable else { return shifted }
        let limited = isLimited(target: target.width, result: resulting.width,
                                sourceVisible: source.visibleFrame.width, sourceFrame: source.frame.width)
            || isLimited(target: target.height, result: resulting.height,
                         sourceVisible: source.visibleFrame.height, sourceFrame: source.frame.height)
        return shifted || limited
    }

    /// One axis looks limited by the old display when the target is larger than that
    /// display, the result is smaller than the target, and the result fits the old
    /// display. A result that is only rounded by the app (Terminal's character grid)
    /// does not count.
    static func isLimited(target: CGFloat, result: CGFloat, sourceVisible: CGFloat, sourceFrame: CGFloat) -> Bool {
        target > sourceVisible + Tolerance.frame
            && result < target - Tolerance.frame
            && result <= sourceFrame + Tolerance.frame
    }
}

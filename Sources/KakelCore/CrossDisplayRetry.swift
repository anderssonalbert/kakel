// Ported from Rectangle (MIT), Rectangle/Managers/WindowManager.swift
// (`crossDisplayRetries`, `settleAcrossDisplays`) at commit 8ab33d0. See NOTICE.md.

import CoreGraphics

/// The second and third write when a window moves to another display (DECISIONS D6).
///
/// macOS limits a window's size to the display it is on while the move happens,
/// so a window moved to a larger display can arrive too small. Kakel then writes
/// the frame again at once, and once more after 25 ms.
public enum CrossDisplayRetry {
    /// Seconds to wait before each retry.
    public static let delays: [Double] = [0, 0.025]

    /// How far the size may be off before Kakel retries. Apps round their sizes.
    public static let tolerance: CGFloat = 1

    /// Whether to write the frame again. Only for a window that moved to another
    /// display, can be resized, and did not get the size Kakel asked for.
    public static func needsRetry(target: CGSize, resulting: CGSize?, movedAcrossDisplays: Bool,
                                  resizable: Bool) -> Bool {
        guard movedAcrossDisplays, resizable, let resulting else { return false }
        return abs(resulting.width - target.width) > tolerance || abs(resulting.height - target.height) > tolerance
    }
}

// Ported from Rectangle (MIT), Rectangle/General/ScreenDetection.swift
// (`screenContaining`, `percentageOf`, `adjacent`, `order` with `.minX`) at commit 8ab33d0.
// See NOTICE.md.

import CoreGraphics

/// Which display a window is on, and the display order (DECISIONS D9, D10).
/// All rects are in Cocoa coordinates.
public enum ScreenMath {
    /// The screen whose frame contains the whole window. Else the screen with the
    /// largest share of the window. Else the first screen. `nil` only when
    /// `screens` is empty.
    public static func screenContaining(_ window: CGRect, in screens: [ScreenInfo]) -> ScreenInfo? {
        if let full = screens.first(where: { $0.frame.contains(window) }) {
            return full
        }
        var best: ScreenInfo?
        var bestShare: CGFloat = 0
        for screen in screens {
            let share = shareOf(window, within: screen.frame)
            if share > bestShare {
                bestShare = share
                best = screen
            }
        }
        return best ?? screens.first
    }

    /// The screen holding most of `rect`, or `nil` when `rect` is on no screen.
    /// Unlike `screenContaining`, there is no fallback to the first screen.
    public static func screenOverlapping(_ rect: CGRect, in screens: [ScreenInfo]) -> ScreenInfo? {
        if let full = screens.first(where: { $0.frame.contains(rect) }) {
            return full
        }
        let best = screens.max { shareOf(rect, within: $0.frame) < shareOf(rect, within: $1.frame) }
        guard let best, shareOf(rect, within: best.frame) > 0 else { return nil }
        return best
    }

    /// The share of `rect`'s area that lies inside `frame`, from 0 to 1.
    static func shareOf(_ rect: CGRect, within frame: CGRect) -> CGFloat {
        let area = rect.width * rect.height
        let overlap = rect.intersection(frame)
        guard area > 0, !overlap.isNull else { return 0 }
        return overlap.width * overlap.height / area
    }

    /// Left to right by `frame.minX`. Screens with the same `minX`: the top one first.
    public static func ordered(_ screens: [ScreenInfo]) -> [ScreenInfo] {
        screens.sorted { lhs, rhs in
            if lhs.frame.minX != rhs.frame.minX { return lhs.frame.minX < rhs.frame.minX }
            return lhs.frame.maxY > rhs.frame.maxY
        }
    }

    /// The screen after `current` in display order, wrapping around.
    /// `nil` when there is only one screen or `current` is not in `screens`.
    public static func next(after current: ScreenInfo, in screens: [ScreenInfo]) -> ScreenInfo? {
        neighbor(of: current, in: screens, step: 1)
    }

    /// The screen before `current` in display order, wrapping around.
    public static func previous(before current: ScreenInfo, in screens: [ScreenInfo]) -> ScreenInfo? {
        neighbor(of: current, in: screens, step: -1)
    }

    private static func neighbor(of current: ScreenInfo, in screens: [ScreenInfo], step: Int) -> ScreenInfo? {
        let order = ordered(screens)
        guard order.count > 1, let index = order.firstIndex(where: { $0.frame == current.frame }) else {
            return nil
        }
        return order[(index + step + order.count) % order.count]
    }
}

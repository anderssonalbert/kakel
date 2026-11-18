// Layout math ported from Rectangle (MIT), Rectangle/WindowCalculation/ at commit 8ab33d0:
// WindowCalculation.swift (`HalfSplitFrameCalculation`), FirstThirdCalculation.swift,
// CenterThirdCalculation.swift, LastThirdCalculation.swift, FirstTwoThirdsCalculation.swift,
// LastTwoThirdsCalculation.swift, MaximizeCalculation.swift, AlmostMaximizeCalculation.swift,
// CenterCalculation.swift, NextPrevDisplayCalculation.swift. Only the first-press rects:
// Kakel has no repeat cycling (DECISIONS D14). See NOTICE.md.

import CoreGraphics

/// Where each action puts a window (DECISIONS section 3). Pure math, Cocoa coordinates.
public enum LayoutEngine {
    /// The new window frame for a first press, with gaps applied where the action
    /// uses them. Same as `place(…, last: nil)`.
    ///
    /// - Parameters:
    ///   - windowFrame: the window's current frame.
    ///   - screen: the screen the window is on (`ScreenMath.screenContaining`).
    ///   - allScreens: every screen, for Next and Previous Display.
    /// - Returns: `nil` for Restore (the app reads `WindowHistory`), and for a
    ///   display move when there is no other screen.
    public static func calculate(action: WindowAction, windowFrame: CGRect, screen: ScreenInfo,
                                 allScreens: [ScreenInfo], settings: LayoutSettings) -> CGRect? {
        place(action: action, windowFrame: windowFrame, screen: screen, allScreens: allScreens,
              settings: settings, last: nil)?.rect
    }

    /// The new window frame and the shape used. `last` is Kakel's last action on this
    /// window (`WindowHistory.willApply`); a repeated press cycles (D14, `RepeatCycle`).
    public static func place(action: WindowAction, windowFrame: CGRect, screen: ScreenInfo,
                             allScreens: [ScreenInfo], settings: LayoutSettings,
                             last: LastAction?) -> Placement? {
        let visible = screen.visibleFrame
        switch action {
        case .restore:
            return nil
        case .nextDisplay, .previousDisplay:
            let target = action == .nextDisplay
                ? ScreenMath.next(after: screen, in: allScreens)
                : ScreenMath.previous(before: screen, in: allScreens)
            guard let target else { return nil }
            return Placement(rect: displayMove(windowFrame: windowFrame, from: visible, to: target.visibleFrame,
                                               settings: settings), layout: action)
        case .almostMaximize:
            return Placement(rect: almostMaximize(in: visible, ratio: settings.almostMaximizeRatio), layout: action)
        case .center:
            return Placement(rect: center(windowFrame, in: visible), layout: action)
        case .leftHalf, .rightHalf, .topHalf, .bottomHalf,
             .topLeft, .topRight, .bottomLeft, .bottomRight,
             .firstThird, .centerThird, .lastThird, .firstTwoThirds, .lastTwoThirds,
             .maximize:
            let landscape = visible.width > visible.height
            let step = RepeatCycle.next(for: action, last: last)
            let rect = snapRect(for: step.layout, in: visible, landscape: landscape, fraction: step.fraction)
            let withGaps = Gaps.apply(rect, sharedEdges: step.layout.gapSharedEdges(landscape: landscape),
                                      gap: settings.gapSize)
            return Placement(rect: withGaps, layout: step.layout, fraction: step.fraction)
        }
    }

    /// The rect for a snap action (halves, corners, thirds, Maximize), without gaps.
    /// `fraction` is the size share for halves, and the width share for corners.
    /// `place` handles the other actions and never passes them here.
    private static func snapRect(for action: WindowAction, in visible: CGRect, landscape: Bool,
                                 fraction: CGFloat) -> CGRect {
        switch action {
        case .leftHalf: return horizontalPart(of: visible, fraction: fraction, atEnd: false)
        case .rightHalf: return horizontalPart(of: visible, fraction: fraction, atEnd: true)
        case .topHalf: return verticalPart(of: visible, fraction: fraction, atTop: true)
        case .bottomHalf: return verticalPart(of: visible, fraction: fraction, atTop: false)
        case .topLeft: return corner(of: visible, right: false, top: true, widthFraction: fraction)
        case .topRight: return corner(of: visible, right: true, top: true, widthFraction: fraction)
        case .bottomLeft: return corner(of: visible, right: false, top: false, widthFraction: fraction)
        case .bottomRight: return corner(of: visible, right: true, top: false, widthFraction: fraction)
        case .firstThird: return third(of: visible, landscape: landscape, position: .first)
        case .centerThird: return third(of: visible, landscape: landscape, position: .center)
        case .lastThird: return third(of: visible, landscape: landscape, position: .last)
        case .firstTwoThirds: return twoThirds(of: visible, landscape: landscape, first: true)
        case .lastTwoThirds: return twoThirds(of: visible, landscape: landscape, first: false)
        case .maximize, .almostMaximize, .center, .restore, .nextDisplay, .previousDisplay: return visible
        }
    }

    // MARK: Halves and corners (HalfSplitFrameCalculation)

    /// Rectangle adds 0.0001 before `floor`, so a value such as 719.99999 becomes 720.
    private static func floorDimension(_ value: CGFloat) -> CGFloat {
        (value + 0.0001).rounded(.down)
    }

    private static func horizontalPart(of visible: CGRect, fraction: CGFloat, atEnd: Bool) -> CGRect {
        var rect = visible
        rect.size.width = floorDimension(visible.width * fraction)
        if atEnd {
            rect.origin.x = visible.maxX - rect.width
        }
        return rect
    }

    private static func verticalPart(of visible: CGRect, fraction: CGFloat, atTop: Bool) -> CGRect {
        var rect = visible
        rect.size.height = floorDimension(visible.height * fraction)
        if atTop {
            rect.origin.y = visible.maxY - rect.height
        }
        return rect
    }

    /// Half height. The width is `widthFraction`: ½ normally, ⅔ or ⅓ while cycling
    /// (Rectangle's "expand horizontally").
    private static func corner(of visible: CGRect, right: Bool, top: Bool, widthFraction: CGFloat) -> CGRect {
        let horizontal = horizontalPart(of: visible, fraction: widthFraction, atEnd: right)
        let vertical = verticalPart(of: visible, fraction: 0.5, atTop: top)
        return CGRect(x: horizontal.minX, y: vertical.minY, width: horizontal.width, height: vertical.height)
    }

    // MARK: Thirds

    private enum ThirdPosition { case first, center, last }

    /// Landscape: left to right. Portrait: top to bottom.
    private static func third(of visible: CGRect, landscape: Bool, position: ThirdPosition) -> CGRect {
        var rect = visible
        if landscape {
            let third = (visible.width / 3).rounded(.down)
            switch position {
            case .first:
                rect.size.width = third
            case .center:
                rect.origin.x = visible.minX + third
                rect.size.width = visible.width - third * 2
            case .last:
                rect.size.width = third
                rect.origin.x = visible.maxX - third
            }
        } else {
            let third = (visible.height / 3).rounded(.down)
            switch position {
            case .first:
                rect.size.height = third
                rect.origin.y = visible.maxY - third
            case .center:
                rect.origin.y = visible.minY + third
                rect.size.height = visible.height - third * 2
            case .last:
                rect.size.height = third
            }
        }
        return rect
    }

    private static func twoThirds(of visible: CGRect, landscape: Bool, first: Bool) -> CGRect {
        var rect = visible
        if landscape {
            rect.size.width = (visible.width * 2 / 3).rounded(.down)
            if !first {
                rect.origin.x = visible.maxX - rect.width
            }
        } else {
            rect.size.height = (visible.height * 2 / 3).rounded(.down)
            if first {
                rect.origin.y = visible.maxY - rect.height
            }
        }
        return rect
    }

    // MARK: Almost Maximize and Center

    /// Rectangle's `round` is half away from zero, the same as Swift's `rounded()`.
    private static func almostMaximize(in visible: CGRect, ratio: CGFloat) -> CGRect {
        let width = (visible.width * ratio).rounded()
        let height = (visible.height * ratio).rounded()
        return CGRect(x: ((visible.width - width) / 2).rounded() + visible.minX,
                      y: ((visible.height - height) / 2).rounded() + visible.minY,
                      width: width, height: height)
    }

    /// Keeps the size and centers the window. An axis larger than the screen fills it.
    /// Both axes larger: the window fills the visible frame.
    private static func center(_ window: CGRect, in visible: CGRect) -> CGRect {
        let tooTall = window.height > visible.height
        let tooWide = window.width > visible.width
        if tooTall, tooWide {
            return visible
        }
        var rect = window
        if tooTall {
            rect.size.height = visible.height
            rect.origin.y = visible.minY
        } else {
            rect.origin.y = ((visible.height - window.height) / 2).rounded() + visible.minY
        }
        if tooWide {
            rect.size.width = visible.width
            rect.origin.x = visible.minX
        } else {
            rect.origin.x = ((visible.width - window.width) / 2).rounded() + visible.minX
        }
        return rect
    }

    // MARK: Next and Previous Display

    /// `DisplayTransfer` with `edgeTolerance = 4 + gapSize` (D11). A window against all
    /// four edges is maximized on the target, with gaps, as Rectangle does.
    private static func displayMove(windowFrame: CGRect, from source: CGRect, to destination: CGRect,
                                    settings: LayoutSettings) -> CGRect {
        let transfer = DisplayTransfer.transferredRect(window: windowFrame, source: source,
                                                       destination: destination,
                                                       edgeTolerance: 4 + settings.gapSize)
        if transfer.sharedEdges == .all {
            return Gaps.apply(destination, sharedEdges: [], gap: settings.gapSize)
        }
        return transfer.rect
    }
}

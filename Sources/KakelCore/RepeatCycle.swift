// Ported from Rectangle (MIT), Rectangle/WindowCalculation/ at commit 8ab33d0:
// RepeatedExecutionsCalculation.swift, RepeatedExecutionsInThirdsCalculation.swift,
// CycleSize.swift, FirstThirdCalculation.swift, LastThirdCalculation.swift,
// FirstTwoThirdsCalculation.swift, LastTwoThirdsCalculation.swift, the corner
// calculations. Mode "cycle sizes on side actions" (`.resize`), sizes ½ ⅔ ⅓,
// corners expand horizontally: The author's Rectangle setup. See NOTICE.md.

import CoreGraphics

/// What a repeated shortcut does (DECISIONS D14).
///
/// - Halves: ½ → ⅔ → ⅓ → ½ on presses of the same action in a row.
/// - Corners: the width cycles the same way; the height stays half.
/// - First Third: → Center Third → Last Third → First Third. Last Third the other way.
/// - First Two Thirds ↔ Last Two Thirds.
///
/// `last` is `nil` for a first press, and after the window moved or was restored.
public enum RepeatCycle {
    /// The shape and, for halves and corners, the size step for this press.
    public static func next(for action: WindowAction, last: LastAction?) -> (layout: WindowAction, size: CycleSize) {
        switch action {
        case .leftHalf, .rightHalf, .topHalf, .bottomHalf, .topLeft, .topRight, .bottomLeft, .bottomRight:
            return (action, size(for: action, last: last))
        case .firstThird:
            return (firstThirdLayout(last), .half)
        case .lastThird:
            return (lastThirdLayout(last), .half)
        case .firstTwoThirds:
            return (last?.layout == .firstTwoThirds ? .lastTwoThirds : .firstTwoThirds, .half)
        case .lastTwoThirds:
            return (last?.layout == .lastTwoThirds ? .firstTwoThirds : .lastTwoThirds, .half)
        case .centerThird, .maximize, .almostMaximize, .center, .restore, .nextDisplay, .previousDisplay:
            return (action, .half)
        }
    }

    /// The first press is ½, the second ⅔, the third ⅓, then ½ again.
    private static func size(for action: WindowAction, last: LastAction?) -> CycleSize {
        guard let last, last.pressed == action else { return .half }
        return CycleSize.after(count: last.count)
    }

    private static func firstThirdLayout(_ last: LastAction?) -> WindowAction {
        switch (last?.pressed, last?.layout) {
        case (.firstThird, .firstThird), (.lastThird, .firstThird): .centerThird
        case (.firstThird, .centerThird): .lastThird
        default: .firstThird
        }
    }

    private static func lastThirdLayout(_ last: LastAction?) -> WindowAction {
        switch (last?.pressed, last?.layout) {
        case (.lastThird, .lastThird), (.firstThird, .lastThird): .centerThird
        case (.lastThird, .centerThird): .firstThird
        default: .lastThird
        }
    }
}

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
    /// Rectangle's default cycle sizes, in cycling order.
    public static let sizes: [CGFloat] = [1.0 / 2, 2.0 / 3, 1.0 / 3]

    /// The shape and, for halves and corners, the size share for this press.
    public static func next(for action: WindowAction, last: LastAction?) -> (layout: WindowAction, fraction: CGFloat) {
        switch action {
        case .leftHalf, .rightHalf, .topHalf, .bottomHalf, .topLeft, .topRight, .bottomLeft, .bottomRight:
            return (action, size(for: action, last: last))
        case .firstThird:
            return (firstThirdLayout(last), sizes[0])
        case .lastThird:
            return (lastThirdLayout(last), sizes[0])
        case .firstTwoThirds:
            return (last?.layout == .firstTwoThirds ? .lastTwoThirds : .firstTwoThirds, sizes[0])
        case .lastTwoThirds:
            return (last?.layout == .lastTwoThirds ? .firstTwoThirds : .lastTwoThirds, sizes[0])
        case .centerThird, .maximize, .almostMaximize, .center, .restore, .nextDisplay, .previousDisplay:
            return (action, sizes[0])
        }
    }

    /// The log name of a size share: "⅔" or "⅓". `nil` for ½, the normal size.
    public static func sizeName(_ fraction: CGFloat) -> String? {
        if abs(fraction - sizes[1]) < 0.001 { return "⅔" }
        if abs(fraction - sizes[2]) < 0.001 { return "⅓" }
        return nil
    }

    /// `count % sizes.count`: the first press is ½, the second ⅔, the third ⅓.
    private static func size(for action: WindowAction, last: LastAction?) -> CGFloat {
        guard let last, last.pressed == action else { return sizes[0] }
        return sizes[last.count % sizes.count]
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

// Ported from Rectangle (MIT), Rectangle/WindowCalculation/CycleSize.swift at commit 8ab33d0.
// Only the sizes the user uses (½ ⅔ ⅓). See NOTICE.md.

import CoreGraphics

/// A size step of a half or a corner width (D14), in cycling order.
public enum CycleSize: Int, CaseIterable, Sendable {
    case half, twoThirds, oneThird

    public var fraction: CGFloat {
        switch self {
        case .half: 1.0 / 2
        case .twoThirds: 2.0 / 3
        case .oneThird: 1.0 / 3
        }
    }

    /// For the log. `nil` for ½, the normal size.
    public var label: String? {
        switch self {
        case .half: nil
        case .twoThirds: "⅔"
        case .oneThird: "⅓"
        }
    }

    /// The step for the `count`-th press in a row: 1 → ⅔, 2 → ⅓, 3 → ½.
    public static func after(count: Int) -> CycleSize {
        allCases[count % allCases.count]
    }
}

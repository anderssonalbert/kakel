// Ported from Rectangle (MIT), Rectangle/WindowAction/WindowAction.swift at commit 8ab33d0:
// the action set, `alternateDefault` shortcuts, `gapsApplicable` and `gapSharedEdge`.
// See NOTICE.md.

/// Kakel's 19 window actions (DECISIONS section 3).
///
/// The raw values are stable. They become the `KeyboardShortcuts.Name` of each action,
/// so changing one loses the user's shortcut for it.
public enum WindowAction: String, CaseIterable, Sendable {
    case leftHalf
    case rightHalf
    case topHalf
    case bottomHalf
    case topLeft
    case topRight
    case bottomLeft
    case bottomRight
    case firstThird
    case centerThird
    case lastThird
    case firstTwoThirds
    case lastTwoThirds
    case maximize
    case almostMaximize
    case center
    case restore
    case nextDisplay
    case previousDisplay

    /// The name in the menu and in settings.
    public var title: String {
        switch self {
        case .leftHalf: "Left Half"
        case .rightHalf: "Right Half"
        case .topHalf: "Top Half"
        case .bottomHalf: "Bottom Half"
        case .topLeft: "Top Left"
        case .topRight: "Top Right"
        case .bottomLeft: "Bottom Left"
        case .bottomRight: "Bottom Right"
        case .firstThird: "First Third"
        case .centerThird: "Center Third"
        case .lastThird: "Last Third"
        case .firstTwoThirds: "First Two Thirds"
        case .lastTwoThirds: "Last Two Thirds"
        case .maximize: "Maximize"
        case .almostMaximize: "Almost Maximize"
        case .center: "Center"
        case .restore: "Restore"
        case .nextDisplay: "Next Display"
        case .previousDisplay: "Previous Display"
        }
    }

    /// Rectangle's `alternateDefault` ("Recommended") shortcut. `nil` means no default.
    public var defaultShortcut: KeyCombo? {
        let ctrlOpt = KeyModifier.control | KeyModifier.option
        let ctrlOptCmd = ctrlOpt | KeyModifier.command
        let keyCode: UInt32
        var modifiers = ctrlOpt
        switch self {
        case .leftHalf: keyCode = KeyCode.leftArrow
        case .rightHalf: keyCode = KeyCode.rightArrow
        case .topHalf: keyCode = KeyCode.upArrow
        case .bottomHalf: keyCode = KeyCode.downArrow
        case .topLeft: keyCode = KeyCode.u
        case .topRight: keyCode = KeyCode.i
        case .bottomLeft: keyCode = KeyCode.j
        case .bottomRight: keyCode = KeyCode.k
        case .firstThird: keyCode = KeyCode.d
        case .centerThird: keyCode = KeyCode.f
        case .lastThird: keyCode = KeyCode.g
        case .firstTwoThirds: keyCode = KeyCode.e
        case .lastTwoThirds: keyCode = KeyCode.t
        case .maximize: keyCode = KeyCode.returnKey
        case .almostMaximize: return nil
        case .center: keyCode = KeyCode.c
        case .restore: keyCode = KeyCode.delete
        case .nextDisplay:
            keyCode = KeyCode.rightArrow
            modifiers = ctrlOptCmd
        case .previousDisplay:
            keyCode = KeyCode.leftArrow
            modifiers = ctrlOptCmd
        }
        return KeyCombo(keyCode: keyCode, modifiers: modifiers)
    }

    /// Whether the gap setting applies (DECISIONS D12).
    public var usesGaps: Bool {
        switch self {
        case .leftHalf, .rightHalf, .topHalf, .bottomHalf,
             .topLeft, .topRight, .bottomLeft, .bottomRight,
             .firstThird, .centerThird, .lastThird, .firstTwoThirds, .lastTwoThirds,
             .maximize:
            true
        case .almostMaximize, .center, .restore, .nextDisplay, .previousDisplay:
            false
        }
    }

    /// Edges that touch another snapped window. These get half a gap, so two
    /// neighbors are one gap apart (DECISIONS section 3). Thirds depend on the
    /// screen's orientation: landscape splits left to right, portrait top to bottom.
    public func gapSharedEdges(landscape: Bool) -> Edges {
        switch self {
        case .leftHalf: .right
        case .rightHalf: .left
        case .topHalf: .bottom
        case .bottomHalf: .top
        case .topLeft: [.bottom, .right]
        case .topRight: [.bottom, .left]
        case .bottomLeft: [.top, .right]
        case .bottomRight: [.top, .left]
        case .firstThird, .firstTwoThirds: landscape ? .right : .bottom
        case .centerThird: landscape ? [.left, .right] : [.top, .bottom]
        case .lastThird, .lastTwoThirds: landscape ? .left : .top
        case .maximize, .almostMaximize, .center, .restore, .nextDisplay, .previousDisplay: []
        }
    }
}

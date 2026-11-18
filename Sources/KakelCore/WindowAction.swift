// Ported from Rectangle (MIT), Rectangle/WindowAction/WindowAction.swift at commit 8ab33d0:
// the action set and `gapSharedEdge`. The default shortcuts are the author's own.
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

    /// The shortcut a new user gets. `nil` means no default.
    ///
    /// The author's shortcuts from the author's Rectangle setup (2026-11-18). They differ from
    /// Rectangle's `alternateDefault`: the halves use ⌃⌥↑ and ⌃⌥↓, so ⌃⌥← and ⌃⌥→
    /// are free for First Third and Last Two Thirds.
    public var defaultShortcut: KeyCombo? {
        let ctrlOpt = KeyModifier.control | KeyModifier.option
        let ctrlOptCmd = ctrlOpt | KeyModifier.command
        switch self {
        case .leftHalf: return KeyCombo(keyCode: KeyCode.upArrow, modifiers: ctrlOpt)
        case .rightHalf: return KeyCombo(keyCode: KeyCode.downArrow, modifiers: ctrlOpt)
        case .topLeft: return KeyCombo(keyCode: KeyCode.u, modifiers: ctrlOpt)
        case .topRight: return KeyCombo(keyCode: KeyCode.i, modifiers: ctrlOpt)
        case .bottomLeft: return KeyCombo(keyCode: KeyCode.j, modifiers: ctrlOpt)
        case .bottomRight: return KeyCombo(keyCode: KeyCode.k, modifiers: ctrlOpt)
        case .firstThird: return KeyCombo(keyCode: KeyCode.leftArrow, modifiers: ctrlOpt)
        case .centerThird: return KeyCombo(keyCode: KeyCode.f, modifiers: ctrlOpt)
        case .lastThird: return KeyCombo(keyCode: KeyCode.g, modifiers: ctrlOpt)
        case .firstTwoThirds: return KeyCombo(keyCode: KeyCode.e, modifiers: ctrlOpt)
        case .lastTwoThirds: return KeyCombo(keyCode: KeyCode.rightArrow, modifiers: ctrlOpt)
        case .maximize: return KeyCombo(keyCode: KeyCode.returnKey, modifiers: ctrlOpt)
        case .nextDisplay: return KeyCombo(keyCode: KeyCode.rightArrow, modifiers: ctrlOptCmd)
        case .previousDisplay: return KeyCombo(keyCode: KeyCode.leftArrow, modifiers: ctrlOptCmd)
        case .topHalf, .bottomHalf, .almostMaximize, .center, .restore: return nil
        }
    }

    /// Edges that touch another snapped window. These get half a gap, so two
    /// neighbors are one gap apart (DECISIONS section 3). Only the snap actions
    /// (halves, corners, thirds, Maximize) use gaps (D12); `LayoutEngine` applies them.
    /// Thirds depend on the screen's orientation: landscape splits left to right,
    /// portrait top to bottom.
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

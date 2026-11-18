/// The groups of actions in Kakel's menu, separated by lines (PLAN Phase 3).
/// Phase 4's Shortcuts page uses the same groups.
public enum MenuLayout {
    public static let groups: [[WindowAction]] = [
        [.leftHalf, .rightHalf, .topHalf, .bottomHalf],
        [.topLeft, .topRight, .bottomLeft, .bottomRight],
        [.firstThird, .centerThird, .lastThird, .firstTwoThirds, .lastTwoThirds],
        [.maximize, .almostMaximize, .center],
        [.restore],
        [.nextDisplay, .previousDisplay],
    ]
}

/// What Kakel last did to a window, for size cycling (DECISIONS D14).
/// Rectangle's `RectangleAction`.
public struct LastAction: Sendable, Equatable {
    /// The action the user pressed.
    public let pressed: WindowAction
    /// The shape Kakel used. Differs from `pressed` while cycling: First Third
    /// pressed twice gives `centerThird`.
    public let layout: WindowAction
    /// Presses of `pressed` in a row, on this window, with no move in between. 1 for the first.
    public let count: Int

    public init(pressed: WindowAction, layout: WindowAction, count: Int) {
        self.pressed = pressed
        self.layout = layout
        self.count = count
    }
}

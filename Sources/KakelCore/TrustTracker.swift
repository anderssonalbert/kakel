/// Follows the Accessibility permission state and reports when it changes,
/// so Kakel logs the state at launch and at each change, not at every check.
public struct TrustTracker: Sendable {
    /// The last state seen. `nil` before the first check.
    public private(set) var isTrusted: Bool?

    public init() {}

    /// Records a check. Returns the new state when it is the first check or a
    /// change, else `nil`.
    public mutating func update(_ trusted: Bool) -> Bool? {
        guard trusted != isTrusted else { return nil }
        isTrusted = trusted
        return trusted
    }
}

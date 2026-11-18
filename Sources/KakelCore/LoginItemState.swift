/// Launch at login as macOS reports it (`SMAppService.Status`), and what the
/// General page says about it (DECISIONS D16, R14).
public enum LoginItemState: Sendable, Equatable {
    /// Kakel starts when the user logs in.
    case enabled
    /// Kakel is registered, but the user must allow it in System Settings → Login Items.
    case requiresApproval
    /// Not registered.
    case off
    /// macOS reports `.notFound`. It does so for an installed app that was never
    /// registered (seen on the author's Mac, Phase 6), so the page treats it like `off`.
    /// A real failure shows as an error when the user turns the toggle on.
    case notFound

    /// The toggle shows on for both `enabled` and `requiresApproval`: Kakel asked
    /// to start at login, and only the approval is missing.
    public var isRequested: Bool {
        self == .enabled || self == .requiresApproval
    }

    /// One line under the toggle.
    public var detail: String {
        switch self {
        case .enabled: "Kakel starts when you log in."
        case .requiresApproval: "Allow Kakel in System Settings → General → Login Items."
        case .off, .notFound: "Kakel does not start when you log in."
        }
    }

    /// The log name, for example "requires approval".
    public var logName: String {
        switch self {
        case .enabled: "enabled"
        case .requiresApproval: "requires approval"
        case .off: "off"
        case .notFound: "not found"
        }
    }
}

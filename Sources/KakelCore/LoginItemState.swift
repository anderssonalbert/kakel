/// Launch at login as macOS reports it (`SMAppService.Status`), and what the
/// General page says about it (DECISIONS D16, R14).
public enum LoginItemState: Sendable, Equatable {
    /// Kakel starts when the user logs in.
    case enabled
    /// Kakel is registered, but the user must allow it in System Settings → Login Items.
    case requiresApproval
    /// Not registered.
    case off
    /// macOS cannot find the app, for example when it runs from `build/`.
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
        case .off: "Kakel does not start when you log in."
        case .notFound: "macOS cannot find Kakel. Install it with make install, then try again."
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

import CoreGraphics

/// Every line Kakel logs (DECISIONS D25). Typed fields only: actions, frames,
/// states, error codes and `LogToken`s. The log cannot take free text, so a window
/// title or other app content cannot reach it.
public enum LogEvent: Sendable, Equatable {
    case launch(bundleID: LogToken, version: LogToken, build: LogToken)
    case quit
    case trust(Bool)
    case action(ActionReport)
    case skipped(WindowAction, bundleID: LogToken, reason: SkipReason)
    /// An Accessibility call failed. `code` is the raw `AXError` value.
    case axError(WindowAction, bundleID: LogToken, call: AXCall, code: Int32)
    /// The user recorded or cleared a shortcut in Settings. `nil` means cleared.
    case shortcutChanged(WindowAction, KeyCombo?)
    /// "Restore Defaults" in Settings.
    case shortcutsReset
    /// Two or more actions share one shortcut (found at launch).
    case duplicateShortcut([WindowAction])
    /// Launch at login after a change in Settings, as macOS reports it.
    case loginItem(LoginItemState)
    /// Registering or removing the login item failed. `code` is the `NSError` code.
    case loginItemFailed(code: Int)
    /// Gap or Almost Maximize size changed in Settings.
    case layoutChanged(LayoutSettings)

    /// The Accessibility calls whose errors Kakel logs.
    public enum AXCall: String, Sendable {
        case setSize = "set size"
        case setPosition = "set position"
    }

    /// Errors go to the error level, everything else to info.
    public var isError: Bool {
        switch self {
        case .axError, .loginItemFailed: true
        default: false
        }
    }

    /// The category in `os.Logger` and in `kakel.log`.
    public var category: String {
        switch self {
        case .launch, .quit: "app"
        case .trust: "permission"
        case .action, .skipped, .axError: "action"
        case .shortcutChanged, .shortcutsReset, .duplicateShortcut: "shortcuts"
        case .loginItem, .loginItemFailed, .layoutChanged: "settings"
        }
    }

    public var message: String {
        switch self {
        case let .launch(bundleID, version, build):
            return "launch: bundle \(bundleID), version \(version) (\(build))"
        case .quit:
            return "quit"
        case let .trust(trusted):
            return "trusted: \(trusted)"
        case let .action(report):
            var line = report.action.rawValue
            if let layout = report.layout, layout != report.action { line += " → \(layout.rawValue)" }
            if let label = report.cycleSize?.label { line += " \(label)" }
            line += " app \(report.bundleID)"
            line += " visible \(Self.format(report.visibleFrame))"
            line += " current \(Self.format(report.current))"
            line += " calculated \(Self.format(report.calculated))"
            line += " resulting \(report.resulting.map(Self.format) ?? "unreadable")"
            line += report.matches ? " match" : " MISMATCH"
            if report.retries > 0 { line += " retried \(report.retries)" }
            if report.clamped { line += " clamped" }
            return line
        case let .skipped(action, bundleID, reason):
            return "\(action.rawValue) app \(bundleID) skipped: \(reason.rawValue)"
        case let .axError(action, bundleID, call, code):
            return "\(action.rawValue) app \(bundleID) \(call.rawValue) failed: AXError \(code)"
        case let .shortcutChanged(action, combo):
            guard let combo else { return "\(action.rawValue) shortcut cleared" }
            return "\(action.rawValue) shortcut set: key \(combo.keyCode) modifiers \(ShortcutFormat.modifierSymbols(combo.modifiers))"
        case .shortcutsReset:
            return "all shortcuts reset to defaults"
        case let .duplicateShortcut(actions):
            return "duplicate shortcut: " + actions.map(\.rawValue).joined(separator: ", ")
        case let .loginItem(state):
            return "launch at login: \(state.logName)"
        case let .loginItemFailed(code):
            return "launch at login change failed: error \(code)"
        case let .layoutChanged(settings):
            return "layout: gap \(Self.number(settings.gapSize)), almost maximize \(Self.number((settings.almostMaximizeRatio * 100).rounded()))%"
        }
    }

    /// `x,y wxh`, with whole numbers printed without a decimal point.
    static func format(_ rect: CGRect) -> String {
        guard !rect.isNull else { return "null" }
        return "\(number(rect.minX)),\(number(rect.minY)) \(number(rect.width))x\(number(rect.height))"
    }

    private static func number(_ value: CGFloat) -> String {
        value == value.rounded() && abs(value) < 1e9 ? String(Int(value)) : String(Double(value))
    }
}

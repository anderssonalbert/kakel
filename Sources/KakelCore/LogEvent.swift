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

    /// The Accessibility calls whose errors Kakel logs.
    public enum AXCall: String, Sendable {
        case setSize = "set size"
        case setPosition = "set position"
    }

    /// Errors go to the error level, everything else to info.
    public var isError: Bool {
        if case .axError = self { return true }
        return false
    }

    /// The category in `os.Logger` and in `kakel.log`.
    public var category: String {
        switch self {
        case .launch, .quit: "app"
        case .trust: "permission"
        case .action, .skipped, .axError: "action"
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
            var line = "\(report.action.rawValue) app \(report.bundleID)"
            line += " visible \(Self.format(report.visibleFrame))"
            line += " current \(Self.format(report.current))"
            line += " calculated \(Self.format(report.calculated))"
            line += " resulting \(report.resulting.map(Self.format) ?? "unreadable")"
            line += report.matches ? " match" : " MISMATCH"
            if report.clamped { line += " clamped" }
            return line
        case let .skipped(action, bundleID, reason):
            return "\(action.rawValue) app \(bundleID) skipped: \(reason.rawValue)"
        case let .axError(action, bundleID, call, code):
            return "\(action.rawValue) app \(bundleID) \(call.rawValue) failed: AXError \(code)"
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

import Foundation
import os

/// Kakel's log (DECISIONS D25). Each line goes to `os.Logger` and to `FileLog`.
///
/// Log actions, bundle IDs, frames, trust state and errors.
/// Never log window titles or other content from other apps.
struct Log {
    static let subsystem = Bundle.main.bundleIdentifier ?? "local.boalbert.kakel"

    private let category: String
    private let logger: Logger

    init(category: String) {
        self.category = category
        logger = Logger(subsystem: Self.subsystem, category: category)
    }

    func info(_ message: String) {
        logger.info("\(message, privacy: .public)")
        FileLog.shared.append(level: "info", category: category, message: message)
    }

    func error(_ message: String) {
        logger.error("\(message, privacy: .public)")
        FileLog.shared.append(level: "error", category: category, message: message)
    }
}

import Foundation
import KakelCore
import os

/// Kakel's log (DECISIONS D25). Each event goes to `os.Logger` and to `FileLog`.
///
/// Only `LogEvent` values can be logged. They have typed fields (action, bundle ID,
/// frames, states, error codes) and no free text, so a window title or other
/// content from another app cannot reach the log.
enum Log {
    static let subsystem = Bundle.main.bundleIdentifier ?? "local.boalbert.kakel"

    static func write(_ event: LogEvent) {
        let logger = Logger(subsystem: subsystem, category: event.category)
        let message = event.message
        if event.isError {
            logger.error("\(message, privacy: .public)")
        } else {
            logger.info("\(message, privacy: .public)")
        }
        FileLog.shared.append(level: event.isError ? "error" : "info", category: event.category, message: message)
    }
}

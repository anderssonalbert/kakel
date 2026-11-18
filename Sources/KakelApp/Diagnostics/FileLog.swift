import Foundation
import os

/// Mirrors log lines to `~/Library/Logs/Kakel/kakel.log` (DECISIONS D25).
/// At 1 MB the file rolls over to `kakel.1.log`. The agent reads this file
/// instead of the system log.
///
/// Each line opens the file with `O_APPEND`, writes and closes. Two running
/// copies of Kakel then never overwrite each other's lines, and a deleted
/// log file is created again on the next line.
final class FileLog {
    static let shared = FileLog(directory: FileManager.default.homeDirectoryForCurrentUser
        .appending(path: "Library/Logs/Kakel", directoryHint: .isDirectory))

    static let maxSize: off_t = 1_000_000

    private let directory: URL
    private let file: URL
    private let rolledFile: URL
    private let fallback = Logger(subsystem: Log.subsystem, category: "filelog")
    private let timestamp = Date.ISO8601FormatStyle(includingFractionalSeconds: true, timeZone: .current)

    init(directory: URL) {
        self.directory = directory
        file = directory.appending(path: "kakel.log")
        rolledFile = directory.appending(path: "kakel.1.log")
    }

    func append(level: String, category: String, message: String) {
        let line = "\(Date().formatted(timestamp)) [\(level)] \(category): \(message)\n"
        do {
            let size = try write(line)
            if size >= Self.maxSize {
                try rollOver()
            }
        } catch {
            fallback.error("cannot write kakel.log: \(error.localizedDescription, privacy: .public)")
        }
    }

    /// Appends one line. Returns the file size after the write.
    private func write(_ line: String) throws -> off_t {
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let fd = open(file.path, O_WRONLY | O_APPEND | O_CREAT | O_CLOEXEC, 0o644)
        guard fd >= 0 else { throw POSIXError(POSIXErrorCode(rawValue: errno) ?? .EIO) }
        defer { close(fd) }

        let bytes = Array(line.utf8)
        let written = bytes.withUnsafeBytes { Darwin.write(fd, $0.baseAddress, $0.count) }
        guard written == bytes.count else { throw POSIXError(POSIXErrorCode(rawValue: errno) ?? .EIO) }

        var info = stat()
        guard fstat(fd, &info) == 0 else { throw POSIXError(POSIXErrorCode(rawValue: errno) ?? .EIO) }
        return info.st_size
    }

    /// `rename` replaces an old `kakel.1.log` in one step.
    private func rollOver() throws {
        guard rename(file.path, rolledFile.path) == 0 else {
            throw POSIXError(POSIXErrorCode(rawValue: errno) ?? .EIO)
        }
    }
}

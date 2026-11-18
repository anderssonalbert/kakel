import Foundation
import os

/// Mirrors log lines to `~/Library/Logs/Kakel/kakel.log` (DECISIONS D25).
/// At 1 MB the file rolls over to `kakel.1.log`. The agent reads this file
/// instead of the system log.
final class FileLog {
    static let shared = FileLog(directory: FileManager.default.homeDirectoryForCurrentUser
        .appending(path: "Library/Logs/Kakel", directoryHint: .isDirectory))

    static let maxSize: UInt64 = 1_000_000

    private let file: URL
    private let rolledFile: URL
    private var handle: FileHandle?
    private let fallback = Logger(subsystem: Log.subsystem, category: "filelog")
    private let timestamp = Date.ISO8601FormatStyle(includingFractionalSeconds: true, timeZone: .current)

    init(directory: URL) {
        file = directory.appending(path: "kakel.log")
        rolledFile = directory.appending(path: "kakel.1.log")
        do {
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        } catch {
            fallback.error("cannot create log folder: \(error.localizedDescription, privacy: .public)")
        }
    }

    func append(level: String, category: String, message: String) {
        let line = "\(Date().formatted(timestamp)) [\(level)] \(category): \(message)\n"
        do {
            let handle = try openHandle()
            try handle.write(contentsOf: Data(line.utf8))
            if try handle.offset() >= Self.maxSize {
                try rollOver()
            }
        } catch {
            fallback.error("cannot write kakel.log: \(error.localizedDescription, privacy: .public)")
        }
    }

    private func openHandle() throws -> FileHandle {
        if let handle { return handle }
        if !FileManager.default.fileExists(atPath: file.path) {
            FileManager.default.createFile(atPath: file.path, contents: nil)
        }
        let newHandle = try FileHandle(forWritingTo: file)
        try newHandle.seekToEnd()
        handle = newHandle
        return newHandle
    }

    private func rollOver() throws {
        try handle?.close()
        handle = nil
        try? FileManager.default.removeItem(at: rolledFile)
        try FileManager.default.moveItem(at: file, to: rolledFile)
    }
}

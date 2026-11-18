import AppKit
import KakelCore

/// Writes a PNG of Kakel's own settings window (DECISIONS D27), so the agent can
/// check a page without Screen Recording. On only when the setting
/// `debugSnapshots` is true:
/// `defaults write local.boalbert.kakel debugSnapshots -bool true`.
///
/// Kakel draws its own view with `cacheDisplay`, so the snapshot cannot show other
/// apps, the menu bar menu, or blur and vibrancy (R20).
enum WindowSnapshot {
    static let directory = FileManager.default.homeDirectoryForCurrentUser
        .appending(path: "Library/Logs/Kakel/snapshots", directoryHint: .isDirectory)
    /// Older snapshots are deleted, so the folder stays small.
    static let keep = 30
    /// SwiftUI lays out a new page after the switch. Wait this many seconds for it.
    static let delay: TimeInterval = 0.6

    static var isOn: Bool {
        UserDefaults.standard.bool(forKey: "debugSnapshots")
    }

    static func capture(_ window: NSWindow, page: String) {
        guard isOn else { return }
        // Not `Task.sleep`: in the release build it crashed in `swift_task_dealloc`
        // (Phase 4, FINDINGS "Surprises"). A plain timer on the main queue does the same job.
        DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
            MainActor.assumeIsolated {
                write(window, page: page)
            }
        }
    }

    private static func write(_ window: NSWindow, page: String) {
        let pageToken = LogToken(page)
        guard let view = window.contentView?.superview ?? window.contentView,
              let bitmap = view.bitmapImageRepForCachingDisplay(in: view.bounds) else {
            return Log.write(.snapshotFailed(page: pageToken))
        }
        view.cacheDisplay(in: view.bounds, to: bitmap)
        // Milliseconds, so two snapshots in one second do not overwrite each other.
        let stamp = Date().formatted(.verbatim(
            "\(year: .defaultDigits)\(month: .twoDigits)\(day: .twoDigits)-\(hour: .twoDigits(clock: .twentyFourHour, hourCycle: .zeroBased))\(minute: .twoDigits)\(second: .twoDigits)\(secondFraction: .fractional(3))",
            timeZone: .current, calendar: .current))
        let name = "\(stamp)-\(page).png"
        do {
            guard let png = bitmap.representation(using: .png, properties: [:]) else {
                return Log.write(.snapshotFailed(page: pageToken))
            }
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
            try png.write(to: directory.appending(path: name))
            Log.write(.snapshot(page: pageToken, file: LogToken(name)))
            prune()
        } catch {
            Log.write(.snapshotFailed(page: pageToken))
        }
    }

    private static func prune() {
        let files = (try? FileManager.default.contentsOfDirectory(at: directory, includingPropertiesForKeys: nil)) ?? []
        let pngs = files.filter { $0.pathExtension == "png" }.sorted { $0.lastPathComponent > $1.lastPathComponent }
        for old in pngs.dropFirst(keep) {
            try? FileManager.default.removeItem(at: old)
        }
    }
}

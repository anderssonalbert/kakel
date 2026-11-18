import Foundation
import KakelCore

/// The Layout page's settings in `UserDefaults` (DECISIONS D15). `LayoutSettings`
/// keeps each value in range, so a bad stored value cannot misplace a window.
@Observable
final class SettingsStore {
    private enum Key {
        static let gapSize = "gapSize"
        static let almostMaximizeRatio = "almostMaximizeRatio"
    }

    /// Seconds a value must stay put before Kakel logs it, so a slider drag or a run
    /// of stepper clicks gives one log line.
    private static let logDelay: TimeInterval = 0.5

    var gapSize: CGFloat {
        didSet {
            UserDefaults.standard.set(Double(gapSize), forKey: Key.gapSize)
            scheduleLog()
        }
    }

    var almostMaximizeRatio: CGFloat {
        didSet {
            UserDefaults.standard.set(Double(almostMaximizeRatio), forKey: Key.almostMaximizeRatio)
            scheduleLog()
        }
    }

    @ObservationIgnored private var lastLogged: LayoutSettings
    @ObservationIgnored private var pendingLog: DispatchWorkItem?

    init() {
        let defaults = UserDefaults.standard
        let standard = LayoutSettings.standard
        let stored = LayoutSettings(
            gapSize: defaults.object(forKey: Key.gapSize) as? Double ?? standard.gapSize,
            almostMaximizeRatio: defaults.object(forKey: Key.almostMaximizeRatio) as? Double ?? standard.almostMaximizeRatio)
        gapSize = stored.gapSize
        almostMaximizeRatio = stored.almostMaximizeRatio
        lastLogged = stored
    }

    /// Read by `ActionExecutor` on every action.
    var settings: LayoutSettings {
        LayoutSettings(gapSize: gapSize, almostMaximizeRatio: almostMaximizeRatio)
    }

    /// Logs the settings once they have settled, and only when they differ from
    /// the last logged values. Works for mouse, keyboard and VoiceOver changes.
    private func scheduleLog() {
        pendingLog?.cancel()
        let work = DispatchWorkItem { [weak self] in
            MainActor.assumeIsolated {
                guard let self, self.settings != self.lastLogged else { return }
                self.lastLogged = self.settings
                Log.write(.layoutChanged(self.settings))
            }
        }
        pendingLog = work
        DispatchQueue.main.asyncAfter(deadline: .now() + Self.logDelay, execute: work)
    }
}

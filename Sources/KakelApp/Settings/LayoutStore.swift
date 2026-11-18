import Foundation
import KakelCore

/// The Layout page's settings in `UserDefaults` (DECISIONS D15). `LayoutSettings`
/// keeps each value in range, so a bad stored value cannot misplace a window.
@Observable
final class LayoutStore {
    private enum Key {
        static let gapSize = "gapSize"
        static let almostMaximizeRatio = "almostMaximizeRatio"
    }

    var gapSize: CGFloat {
        didSet { save() }
    }

    var almostMaximizeRatio: CGFloat {
        didSet { save() }
    }

    init() {
        let defaults = UserDefaults.standard
        let stored = LayoutSettings(
            gapSize: defaults.object(forKey: Key.gapSize) as? Double ?? 0,
            almostMaximizeRatio: defaults.object(forKey: Key.almostMaximizeRatio) as? Double ?? 0.9)
        gapSize = stored.gapSize
        almostMaximizeRatio = stored.almostMaximizeRatio
    }

    /// Read by `ActionExecutor` on every action.
    var settings: LayoutSettings {
        LayoutSettings(gapSize: gapSize, almostMaximizeRatio: almostMaximizeRatio)
    }

    /// Writes one log line. The page calls it when a change is done, not for every
    /// step of a slider drag.
    func logChange() {
        Log.write(.layoutChanged(settings))
    }

    private func save() {
        let checked = settings
        UserDefaults.standard.set(Double(checked.gapSize), forKey: Key.gapSize)
        UserDefaults.standard.set(Double(checked.almostMaximizeRatio), forKey: Key.almostMaximizeRatio)
    }
}

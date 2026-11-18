// Adapted from Clip (the author's app), Sources/ClipApp/Settings/ShortcutRecorder.swift.

import AppKit
import KakelCore
import KeyboardShortcuts

/// Records a new shortcut for one action at a time (D20): click the field, press the keys.
///
/// While recording, all of Kakel's hotkeys are off, so pressing an existing
/// shortcut does not move a window. Key presses are read with a local event
/// monitor, which only sees events sent to Kakel's own windows. Escape, or
/// Delete without modifiers, cancels.
///
/// Before saving, the recorder checks `ShortcutRules` (key rules and duplicates
/// between Kakel's actions) and refuses shortcuts that macOS already uses.
@Observable
final class ShortcutRecorder {
    /// The action being recorded, if any.
    private(set) var recording: WindowAction?
    /// Modifiers held down right now, for live feedback, for example "⌃⌥".
    private(set) var liveModifiers = ""
    /// The latest refusal, shown under the action's row.
    private(set) var error: (action: WindowAction, message: String)?
    /// Bumped after every change, so the page shows the new shortcuts.
    private(set) var revision = 0

    @ObservationIgnored private var monitor: Any?
    @ObservationIgnored private var resignObserver: NSObjectProtocol?

    private enum Key {
        static let escape: UInt16 = 53
        static let delete: UInt16 = 51
    }

    func toggle(_ action: WindowAction) {
        if recording == action { cancel() } else { start(action) }
    }

    func start(_ action: WindowAction) {
        cancel()
        recording = action
        error = nil
        liveModifiers = ""
        KeyboardShortcuts.isEnabled = false

        monitor = NSEvent.addLocalMonitorForEvents(matching: [.keyDown, .flagsChanged]) { [weak self] event in
            guard let self else { return event }
            return self.handle(event)
        }
        // Stop when the settings window loses focus, so no half-recorded state is left behind.
        resignObserver = NotificationCenter.default.addObserver(
            forName: NSWindow.didResignKeyNotification, object: nil, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.cancel() }
        }
    }

    func cancel() {
        guard recording != nil else { return }
        recording = nil
        liveModifiers = ""
        if let monitor {
            NSEvent.removeMonitor(monitor)
            self.monitor = nil
        }
        if let resignObserver {
            NotificationCenter.default.removeObserver(resignObserver)
            self.resignObserver = nil
        }
        KeyboardShortcuts.isEnabled = true
    }

    func clear(_ action: WindowAction) {
        cancel()
        Shortcuts.set(nil, for: action)
        error = nil
        revision += 1
    }

    func restoreDefaults() {
        cancel()
        Shortcuts.resetAll()
        error = nil
        revision += 1
    }

    /// Returns `nil` for every key it handles, so the keys do not reach other controls.
    private func handle(_ event: NSEvent) -> NSEvent? {
        guard let action = recording else { return event }
        let modifiers = Shortcuts.carbonModifiers(event.modifierFlags)

        if event.type == .flagsChanged {
            liveModifiers = ShortcutFormat.modifierSymbols(modifiers)
            return event
        }
        if modifiers == 0 && (event.keyCode == Key.escape || event.keyCode == Key.delete) {
            cancel()
            return nil
        }

        let combo = KeyCombo(keyCode: UInt32(event.keyCode), modifiers: modifiers)
        if let problem = ShortcutRules.problem(combo, for: action, assigned: Shortcuts.assigned) {
            // Keep recording, so the user can try another combination at once.
            error = (action, problem.message)
            return nil
        }
        if Shortcuts.isTakenBySystem(combo) {
            error = (action, "macOS already uses \(Shortcuts.text(combo)). Choose another shortcut.")
            return nil
        }

        cancel()
        Shortcuts.set(combo, for: action)
        error = nil
        revision += 1
        return nil
    }
}

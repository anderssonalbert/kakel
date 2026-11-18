// Adapted from Clip (the author's app), Sources/ClipApp/Settings/ShortcutRecorder.swift.

import AppKit
import KakelCore

/// Records a new shortcut for one action at a time (D20): click the field, press the keys.
///
/// While recording, all of Kakel's hotkeys are off (`HotkeyGate`), so pressing an
/// existing shortcut does not move a window. Key presses are read with a local
/// event monitor, which only sees events sent to Kakel's own windows. Escape, or
/// Delete without modifiers, cancels. So does leaving the settings window or
/// switching to another app, so the hotkeys never stay off by accident.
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
    /// The current shortcut of each action, read again after every change.
    private(set) var current: [WindowAction: KeyCombo] = Shortcuts.assigned

    /// The settings window. Recording stops when it stops being the key window.
    @ObservationIgnored weak var window: NSWindow?

    @ObservationIgnored private var monitor: Any?
    @ObservationIgnored private var observers: [NSObjectProtocol] = []

    func toggle(_ action: WindowAction) {
        if recording == action { cancel() } else { start(action) }
    }

    func start(_ action: WindowAction) {
        cancel()
        recording = action
        error = nil
        liveModifiers = ""
        HotkeyGate.setRecording(true)

        monitor = NSEvent.addLocalMonitorForEvents(matching: [.keyDown, .flagsChanged]) { [weak self] event in
            guard let self else { return event }
            return self.handle(event)
        }
        // Stop when the settings window loses focus or Kakel stops being the
        // active app, so no half-recorded state is left behind.
        let center = NotificationCenter.default
        observers = [
            center.addObserver(forName: NSWindow.didResignKeyNotification, object: window, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated { self?.cancel() }
            },
            center.addObserver(forName: NSApplication.didResignActiveNotification, object: nil, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated { self?.cancel() }
            },
        ]
    }

    func cancel() {
        guard recording != nil else { return }
        recording = nil
        liveModifiers = ""
        if let monitor {
            NSEvent.removeMonitor(monitor)
            self.monitor = nil
        }
        observers.forEach(NotificationCenter.default.removeObserver)
        observers = []
        HotkeyGate.setRecording(false)
    }

    func clear(_ action: WindowAction) {
        cancel()
        Shortcuts.set(nil, for: action)
        error = nil
        current = Shortcuts.assigned
    }

    func restoreDefaults() {
        cancel()
        Shortcuts.resetAll()
        error = nil
        current = Shortcuts.assigned
    }

    /// Returns `nil` for every key it handles, so the keys do not reach other controls.
    private func handle(_ event: NSEvent) -> NSEvent? {
        guard let action = recording else { return event }
        let modifiers = Shortcuts.carbonModifiers(event.modifierFlags)

        if event.type == .flagsChanged {
            liveModifiers = ShortcutFormat.modifierSymbols(modifiers)
            return event
        }
        let keyCode = UInt32(event.keyCode)
        if modifiers == 0 && (keyCode == KeyCode.escape || keyCode == KeyCode.delete) {
            cancel()
            return nil
        }

        let combo = KeyCombo(keyCode: keyCode, modifiers: modifiers)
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
        current = Shortcuts.assigned
        return nil
    }
}

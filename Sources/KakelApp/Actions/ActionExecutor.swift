// Simplified port of Rectangle (MIT), Rectangle/Managers/WindowManager.swift
// (plan, calculate, write, best-effort clamp, record history) at commit 8ab33d0.
// See NOTICE.md.

import AppKit
import KakelCore

/// Runs one action on the front window of an app (PLAN Phase 3):
/// window → screen → `LayoutEngine` (with gaps) → flip → write → read back →
/// clamp → `RestoreHistory`. Logs one line per action. Beeps when nothing moves.
final class ActionExecutor {
    private var history = RestoreHistory<AXUIElement>()

    /// Read on each action. Phase 6 connects the settings page.
    var settings: () -> LayoutSettings = { .standard }

    /// `app` is the app that was in front when the menu opened (R6), or the
    /// front app for a hotkey.
    func run(_ action: WindowAction, in app: NSRunningApplication?) {
        guard let app else { return skip(action, nil, .noFrontApp) }
        guard app.processIdentifier != ProcessInfo.processInfo.processIdentifier else {
            return skip(action, app.bundleIdentifier, .kakelInFront)
        }

        let window: AXWindow
        switch AXWindow.front(of: app) {
        case .window(let found): window = found
        case .noWindow: return skip(action, app.bundleIdentifier, .noWindow)
        case .sheet: return skip(action, app.bundleIdentifier, .sheet)
        }
        guard let current = window.frame else { return skip(action, window.bundleID, .noFrame) }

        let screens = ScreenProvider.screens()
        let primaryMaxY = ScreenProvider.primaryMaxY
        let settings = settings()
        guard let screen = ScreenMath.screenContaining(Coordinates.flip(current, primaryMaxY: primaryMaxY),
                                                       in: screens) else {
            return skip(action, window.bundleID, .noFrame)
        }

        let target: CGRect
        if action == .restore {
            guard let saved = history.restoreFrame(window.element) else {
                return skip(action, window.bundleID, .noRestoreFrame)
            }
            target = saved
        } else {
            guard let calculated = LayoutEngine.calculate(
                action: action, windowFrame: Coordinates.flip(current, primaryMaxY: primaryMaxY),
                screen: screen, allScreens: screens, settings: settings) else {
                return skip(action, window.bundleID, .noOtherDisplay)
            }
            target = Coordinates.flip(calculated, primaryMaxY: primaryMaxY)
            history.willApply(window.element, currentFrame: current)
        }

        logFailures(window.setFrame(target), action: action, window: window)
        var resulting = window.frame ?? target

        // Clamp to the display the window was meant for (D6).
        let targetScreen = ScreenMath.screenContaining(Coordinates.flip(target, primaryMaxY: primaryMaxY),
                                                       in: screens) ?? screen
        let visible = Coordinates.flip(targetScreen.visibleFrame, primaryMaxY: primaryMaxY)
        let constrained = Clamp.constrained(resulting, to: visible, gap: settings.gapSize)
        let clamped = constrained != resulting
        if clamped {
            logFailures(window.move(to: constrained.origin), action: action, window: window)
            resulting = window.frame ?? constrained
        }

        if action != .restore {
            history.didApply(window.element, resultingFrame: resulting)
        }
        Log.write(.action(ActionReport(action: action, bundleID: window.bundleID, visibleFrame: visible,
                                       current: current, calculated: target, resulting: resulting,
                                       clamped: clamped)))
    }

    private func skip(_ action: WindowAction, _ bundleID: String?, _ reason: SkipReason) {
        Log.write(.skipped(action, bundleID: bundleID, reason: reason))
        NSSound.beep()
    }

    private func logFailures(_ failures: [(LogEvent.AXCall, AXError)], action: WindowAction, window: AXWindow) {
        for (call, error) in failures {
            Log.write(.axError(action, bundleID: window.bundleID, call: call, code: error.rawValue))
        }
    }
}

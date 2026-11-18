// Simplified port of Rectangle (MIT), Rectangle/Managers/WindowManager.swift
// (plan, calculate, write, best-effort clamp, record history, restore) at commit 8ab33d0.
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
        guard let app else { return skip(action, .unknown, .noFrontApp) }
        let appID = LogToken(app.bundleIdentifier)
        guard app.processIdentifier != ProcessInfo.processInfo.processIdentifier else {
            return skip(action, appID, .kakelInFront)
        }

        let window: AXWindow
        switch AXWindow.front(of: app) {
        case .window(let found): window = found
        case .noWindow: return skip(action, appID, .noWindow)
        case .sheet: return skip(action, appID, .sheet)
        case .notResponding: return skip(action, appID, .appNotResponding)
        }
        guard let current = window.frame else { return skip(action, appID, .noFrame) }

        let screens = ScreenProvider.screens()
        let primaryMaxY = ScreenProvider.primaryMaxY
        let settings = settings()
        guard let screen = ScreenMath.screenContaining(Coordinates.flip(current, primaryMaxY: primaryMaxY),
                                                       in: screens) else {
            return skip(action, appID, .noScreen)
        }

        let target: CGRect
        if action == .restore {
            guard let saved = history.restoreFrame(window.element) else {
                return skip(action, appID, .noRestoreFrame)
            }
            target = saved
        } else {
            guard let calculated = LayoutEngine.calculate(
                action: action, windowFrame: Coordinates.flip(current, primaryMaxY: primaryMaxY),
                screen: screen, allScreens: screens, settings: settings) else {
                return skip(action, appID, .noOtherDisplay)
            }
            target = Coordinates.flip(calculated, primaryMaxY: primaryMaxY)
            history.willApply(window.element, currentFrame: current)
        }

        // The display the window was meant for, for the clamp and the log (D6).
        let targetScreen = ScreenMath.screenContaining(Coordinates.flip(target, primaryMaxY: primaryMaxY),
                                                       in: screens) ?? screen
        let visible = Coordinates.flip(targetScreen.visibleFrame, primaryMaxY: primaryMaxY)
        let movedAcrossDisplays = targetScreen.frame != screen.frame

        let outcome = window.withEnhancedUIOff { () -> (resulting: CGRect?, clamped: Bool, retries: Int) in
            var failures = window.setFrame(target)
            logFailures(failures, action: action, window: window)
            if failures.contains(where: { $0.1 == .cannotComplete }) { return (nil, false, 0) }

            // D6: macOS may limit the size to the old display during the move.
            var resulting = window.frame
            var retries = 0
            let resizable = window.isResizable
            for delay in CrossDisplayRetry.delays {
                guard CrossDisplayRetry.needsRetry(target: target.size, resulting: resulting?.size,
                                                   movedAcrossDisplays: movedAcrossDisplays,
                                                   resizable: resizable) else { break }
                // A short block on the main thread, once, and only after a display move.
                // Not `Task.sleep` (see FINDINGS, "Surprises").
                if delay > 0 { Thread.sleep(forTimeInterval: delay) }
                failures = window.setFrame(target)
                logFailures(failures, action: action, window: window)
                retries += 1
                if failures.contains(where: { $0.1 == .cannotComplete }) { return (nil, false, retries) }
                resulting = window.frame
            }
            // Restore puts the window back exactly, also where it hung off the screen
            // before (D13). Other actions move a window that could not shrink back on.
            guard action != .restore, let resulting,
                  let correction = Clamp.correction(for: resulting, on: visible, gap: settings.gapSize) else {
                return (resulting, false, retries)
            }
            logFailures(window.move(to: correction.origin), action: action, window: window)
            return (window.frame, true, retries)
        }
        guard let outcome else { return skip(action, appID, .appNotResponding) }

        if action != .restore, let resulting = outcome.resulting {
            history.didApply(window.element, resultingFrame: resulting)
        }
        Log.write(.action(ActionReport(action: action, bundleID: window.bundleID, visibleFrame: visible,
                                       current: current, calculated: target, resulting: outcome.resulting,
                                       clamped: outcome.clamped, retries: outcome.retries)))
    }

    private func skip(_ action: WindowAction, _ bundleID: LogToken, _ reason: SkipReason) {
        Log.write(.skipped(action, bundleID: bundleID, reason: reason))
        NSSound.beep()
    }

    private func logFailures(_ failures: [(LogEvent.AXCall, AXError)], action: WindowAction, window: AXWindow) {
        for (call, error) in failures {
            Log.write(.axError(action, bundleID: window.bundleID, call: call, code: error.rawValue))
        }
    }
}

// Simplified port of Rectangle (MIT), Rectangle/Managers/WindowManager.swift
// (plan, calculate, write, best-effort clamp, record history, restore) at commit 8ab33d0.
// See NOTICE.md.

import AppKit
import KakelCore

/// Runs one action on the front window of an app (PLAN Phase 3):
/// window → screen → `LayoutEngine` (with gaps) → flip → write → read back →
/// clamp → `WindowHistory`. Logs one line per action. Beeps when nothing moves.
/// A repeated press cycles (D14, `RepeatCycle`).
final class ActionExecutor {
    private var history = WindowHistory<AXUIElement>()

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

        let resizable = window.isResizable
        let target: CGRect
        let layout: WindowAction
        var size = CycleSize.half
        if action == .restore {
            guard let saved = history.restoreFrame(window.element) else {
                return skip(action, appID, .noRestoreFrame)
            }
            target = saved
            layout = action
        } else {
            // A fixed-size window does not cycle: only its position could change,
            // so a repeat would just slide it sideways.
            let last = resizable ? history.lastAction(window.element, currentFrame: current) : nil
            guard let placement = LayoutEngine.place(
                action: action, windowFrame: Coordinates.flip(current, primaryMaxY: primaryMaxY),
                screen: screen, allScreens: screens, settings: settings, last: last) else {
                return skip(action, appID, .noOtherDisplay)
            }
            // Only now, so a skipped action leaves the history alone.
            history.willApply(window.element, currentFrame: current)
            target = Coordinates.flip(placement.rect, primaryMaxY: primaryMaxY)
            layout = placement.layout
            size = placement.size
        }

        // The display the window was meant for, for the clamp and the log (D6). A frame on
        // no screen (Restore can bring one back) counts as staying on the current display.
        let landing = ScreenMath.screenOverlapping(Coordinates.flip(target, primaryMaxY: primaryMaxY), in: screens)
        let targetScreen = landing ?? screen
        let move = Move(action: action, layout: layout, cycleSize: size,
                        window: window, current: current, target: target,
                        visible: Coordinates.flip(targetScreen.visibleFrame, primaryMaxY: primaryMaxY),
                        sourceScreen: targetScreen.frame != screen.frame ? screen : nil,
                        resizable: resizable, gap: settings.gapSize)

        switch window.withEnhancedUIOff({ write(move) }) {
        case nil:
            skip(action, appID, .appNotResponding)
        case .timedOut:
            finish(move, resulting: nil, retries: 0, writeFailed: true)
        case let .read(frame, failed):
            settle(move, resulting: frame, retries: 0, writeFailed: failed, delays: CrossDisplayRetry.delays[...])
        }
    }

    /// The outcome of one write.
    private enum WriteResult {
        /// The app stopped answering during the write.
        case timedOut
        /// The frame read back, `nil` when unreadable. `failed` when a write call
        /// returned an error, for example on a full-screen window.
        case read(CGRect?, failed: Bool)
    }

    /// One action after its target is known.
    private struct Move {
        let action: WindowAction
        /// The shape used: `action`, or the one a repeat cycled to.
        let layout: WindowAction
        /// The size step of a half or corner, for the log.
        let cycleSize: CycleSize
        let window: AXWindow
        let current: CGRect
        let target: CGRect
        /// The target display's visible frame, in Accessibility coordinates.
        let visible: CGRect
        /// The display the window came from, or `nil` when it stays on one display.
        let sourceScreen: ScreenInfo?
        let resizable: Bool
        let gap: CGFloat
    }

    /// Writes the target and reads the window back.
    private func write(_ move: Move) -> WriteResult {
        let failures = move.window.setFrame(move.target, resizable: move.resizable)
        logFailures(failures, action: move.action, window: move.window)
        if failures.contains(where: { $0.1 == .cannotComplete }) { return .timedOut }
        return .read(move.window.frame, failed: !failures.isEmpty)
    }

    /// D6: writes again while macOS has not given the window its frame on the new
    /// display, at once and then after 25 ms. The wait runs on the main queue,
    /// so Kakel does not block. A retry that times out keeps the last good result.
    private func settle(_ move: Move, resulting: CGRect?, retries: Int, writeFailed: Bool,
                        delays: ArraySlice<Double>) {
        guard let delay = delays.first,
              CrossDisplayRetry.needsRetry(target: move.target, resulting: resulting,
                                           sourceScreen: move.sourceScreen, resizable: move.resizable) else {
            return finish(move, resulting: resulting, retries: retries, writeFailed: writeFailed)
        }
        let retry = { [weak self] in
            guard let self else { return }
            switch move.window.withEnhancedUIOff({ self.write(move) }) {
            case let .read(frame, failed):
                self.settle(move, resulting: frame ?? resulting, retries: retries + 1, writeFailed: failed,
                            delays: delays.dropFirst())
            case nil, .timedOut:
                // The app stopped answering: keep the last frame Kakel read.
                self.finish(move, resulting: resulting, retries: retries + 1, writeFailed: true)
            }
        }
        if delay > 0 {
            DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
                MainActor.assumeIsolated { retry() }
            }
        } else {
            retry()
        }
    }

    /// Clamp, history and the log line.
    private func finish(_ move: Move, resulting: CGRect?, retries: Int, writeFailed: Bool) {
        var final = resulting
        var clamped = false
        // Restore puts the window back exactly, also where it hung off the screen
        // before (D13). Other actions move a window that could not shrink back on.
        // After a refused write (for example a full-screen window) the window is not
        // where Kakel aimed, so there is nothing to clamp.
        if move.action != .restore, !writeFailed, let resulting,
           let correction = Clamp.correction(for: resulting, on: move.visible, gap: move.gap) {
            let moved = move.window.withEnhancedUIOff { () -> CGRect? in
                self.logFailures(move.window.move(to: correction.origin), action: move.action, window: move.window)
                return move.window.frame
            }
            final = moved.flatMap { $0 } ?? resulting
            clamped = true
        }
        if move.action != .restore, let final {
            // A refused write did not reach the step, so it does not count as a press.
            if !writeFailed {
                history.didApply(move.window.element, resultingFrame: final, pressed: move.action, layout: move.layout)
            }
        }
        Log.write(.action(ActionReport(action: move.action, bundleID: move.window.bundleID,
                                       visibleFrame: move.visible, current: move.current,
                                       calculated: move.target, resulting: final,
                                       clamped: clamped, retries: retries,
                                       layout: move.layout != move.action ? move.layout : nil,
                                       cycleSize: move.cycleSize)))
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

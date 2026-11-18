// Polling and the settings link follow Rectangle (MIT),
// Rectangle/AccessibilityAuthorization/AccessibilityAuthorization.swift and
// AccessibilityView.swift at commit 8ab33d0. See NOTICE.md.

import AppKit
import KakelCore
import Observation

/// The Accessibility permission (PLAN Phase 2, DECISIONS section 4).
///
/// At launch Kakel checks the permission. If it is missing, macOS shows its prompt
/// once, and Kakel checks again every 0.5 s until the user grants it. While trusted,
/// Kakel checks every 5 s, so it also notices when the permission is removed.
/// Opening the menu checks at once. Observable, so the General page shows the
/// state from this poll and needs no poll of its own.
@Observable
final class AXPermission {
    /// Deep link to Privacy & Security → Accessibility (verified in Rectangle).
    private static let settingsURL = URL(
        string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")

    /// The key behind `kAXTrustedCheckOptionPrompt`. The global itself is a `var`,
    /// which Swift 6 does not allow from concurrent code.
    private static let promptOption = "AXTrustedCheckOptionPrompt"

    private var tracker = TrustTracker()
    @ObservationIgnored private var timer: Timer?

    /// Seconds between checks while Kakel waits for the permission.
    private static let untrustedInterval: TimeInterval = 0.5
    /// Seconds between checks while Kakel has the permission.
    private static let trustedInterval: TimeInterval = 5

    /// Called on the main thread with the state at launch, from `start()`, and at
    /// each change after that. Set it before calling `start()`.
    @ObservationIgnored var onChange: ((Bool) -> Void)?

    var isTrusted: Bool { tracker.isTrusted ?? false }

    /// Logs the state at launch and starts polling. Shows macOS's prompt when
    /// Kakel is not trusted.
    func start() {
        check()
        guard !isTrusted else { return }
        let options = [Self.promptOption: true] as CFDictionary
        _ = AXIsProcessTrustedWithOptions(options)
    }

    /// Checks again now, for example when the menu opens.
    func check() {
        guard let changed = tracker.update(AXIsProcessTrusted()) else { return }
        Log.write(.trust(changed))
        schedulePolling(every: changed ? Self.trustedInterval : Self.untrustedInterval)
        onChange?(changed)
    }

    func openSettings() {
        guard let url = Self.settingsURL else { return }
        NSWorkspace.shared.open(url)
    }

    /// Replaces the running timer. `check()` calls it on each change.
    private func schedulePolling(every interval: TimeInterval) {
        timer?.invalidate()
        let timer = Timer(timeInterval: interval, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated {
                self?.check()
            }
        }
        timer.tolerance = interval / 5
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }
}

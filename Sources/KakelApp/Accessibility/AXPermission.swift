// Polling and the settings link follow Rectangle (MIT),
// Rectangle/AccessibilityAuthorization/AccessibilityAuthorization.swift and
// AccessibilityView.swift at commit 8ab33d0. See NOTICE.md.

import AppKit
import KakelCore

/// The Accessibility permission (PLAN Phase 2, DECISIONS section 4).
///
/// At launch Kakel checks the permission. If it is missing, macOS shows its prompt
/// once, and Kakel checks again every 0.5 s until the user grants it. Opening the
/// menu checks again too, so the menu also notices when the permission is removed.
final class AXPermission {
    /// Deep link to Privacy & Security → Accessibility (verified in Rectangle).
    private static let settingsURL = URL(
        string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")

    /// The key behind `kAXTrustedCheckOptionPrompt`. The global itself is a `var`,
    /// which Swift 6 does not allow from concurrent code.
    private static let promptOption = "AXTrustedCheckOptionPrompt"

    private let log = Log(category: "permission")
    private var tracker = TrustTracker()
    private var timer: Timer?

    /// Called on the main thread when the state changes after launch.
    var onChange: ((Bool) -> Void)?

    var isTrusted: Bool { tracker.isTrusted ?? false }

    /// Logs the state at launch. Shows macOS's prompt and starts polling when
    /// Kakel is not trusted.
    func start() {
        check()
        guard !isTrusted else { return }
        let options = [Self.promptOption: true] as CFDictionary
        _ = AXIsProcessTrustedWithOptions(options)
        startPolling()
    }

    /// Checks again now, for example when the menu opens.
    func check() {
        guard let changed = tracker.update(AXIsProcessTrusted()) else { return }
        log.info("trusted: \(changed)")
        if changed {
            stopPolling()
        } else {
            startPolling()
        }
        onChange?(changed)
    }

    func openSettings() {
        guard let url = Self.settingsURL else { return }
        NSWorkspace.shared.open(url)
    }

    private func startPolling() {
        guard timer == nil else { return }
        let timer = Timer(timeInterval: 0.5, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated {
                self?.check()
            }
        }
        timer.tolerance = 0.1
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    private func stopPolling() {
        timer?.invalidate()
        timer = nil
    }
}

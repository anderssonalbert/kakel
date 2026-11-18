import CoreGraphics
import KakelCore
import Testing

/// The log tells the user and the agent what each action did, in one line.
struct LogEventTests {
    private func report(resulting: CGRect?, clamped: Bool = false) -> ActionReport {
        ActionReport(action: .leftHalf, bundleID: LogToken("com.apple.finder"),
                     visibleFrame: rect(0, 38, 1512, 944), current: rect(100, 200, 400, 300),
                     calculated: rect(0, 38, 756, 944), resulting: resulting, clamped: clamped)
    }

    @Test("An action line shows the app, the screen and all three frames")
    func actionLine() {
        let line = LogEvent.action(report(resulting: rect(0, 38, 756, 944))).message
        #expect(line == "leftHalf app com.apple.finder visible 0,38 1512x944 current 100,200 400x300"
            + " calculated 0,38 756x944 resulting 0,38 756x944 match")
    }

    @Test("A window that ends up somewhere else is marked as a mismatch")
    func mismatch() {
        let line = LogEvent.action(report(resulting: rect(0, 38, 760, 944), clamped: true)).message
        #expect(line.hasSuffix("resulting 0,38 760x944 MISMATCH clamped"))
    }

    @Test("A repeated press says where it cycled to")
    func cycled() {
        var moved = report(resulting: rect(0, 38, 756, 944))
        moved.layout = .leftHalf
        moved.cycleSize = .twoThirds
        #expect(LogEvent.action(moved).message.hasPrefix("leftHalf ⅔ app com.apple.finder"))
        var third = report(resulting: rect(0, 38, 756, 944))
        third.action = .firstThird
        third.layout = .centerThird
        #expect(LogEvent.action(third).message.hasPrefix("firstThird → centerThird app"))
    }

    @Test("A move that needed a second write across displays says so")
    func retried() {
        var moved = report(resulting: rect(0, 38, 756, 944))
        moved.retries = 1
        #expect(LogEvent.action(moved).message.hasSuffix(" match retried 1"))
    }

    @Test("A window within 1 pt of the calculated frame matches")
    func tolerance() {
        #expect(report(resulting: rect(1, 38, 755, 945)).matches)
        #expect(!report(resulting: rect(2, 38, 756, 944)).matches)
    }

    @Test("Half points are logged as they are")
    func halfPoints() {
        let line = LogEvent.action(report(resulting: rect(0, 38.5, 756, 943.5))).message
        #expect(line.contains("resulting 0,38.5 756x943.5"))
    }

    @Test("A window that does not answer after the move is logged as unreadable, not as a match")
    func unreadableResult() {
        let unreadable = report(resulting: nil)
        #expect(!unreadable.matches)
        #expect(LogEvent.action(unreadable).message.hasSuffix("resulting unreadable MISMATCH"))
    }

    @Test("A skipped action says why")
    func skipped() {
        #expect(LogEvent.skipped(.center, bundleID: LogToken(nil), reason: .noWindow).message
            == "center app unknown skipped: no window")
        #expect(LogEvent.skipped(.restore, bundleID: LogToken("com.apple.Safari"), reason: .noRestoreFrame).message
            == "restore app com.apple.Safari skipped: Kakel never moved this window")
    }

    @Test("A failed Accessibility call is logged as an error with its code")
    func axError() {
        let event = LogEvent.axError(.maximize, bundleID: LogToken("com.apple.Terminal"), call: .setSize, code: -25204)
        #expect(event.isError)
        #expect(event.message == "maximize app com.apple.Terminal set size failed: AXError -25204")
    }

    @Test("A shortcut change in Settings is logged with its key, not its text")
    func shortcutChanged() {
        let combo = KeyCombo(keyCode: KeyCode.upArrow, modifiers: KeyModifier.control | KeyModifier.option)
        #expect(LogEvent.shortcutChanged(.leftHalf, combo).message == "leftHalf shortcut set: key 126 modifiers ⌃⌥")
        #expect(LogEvent.shortcutChanged(.center, nil).message == "center shortcut cleared")
        #expect(LogEvent.shortcutsReset.category == "shortcuts")
        #expect(LogEvent.duplicateShortcut([.maximize, .almostMaximize]).message
            == "duplicate shortcut: maximize, almostMaximize")
    }

    @Test("Settings changes are logged with their new values")
    func settingsChanges() {
        #expect(LogEvent.loginItem(.requiresApproval).message == "launch at login: requires approval")
        #expect(LogEvent.loginItemFailed(code: 1).isError)
        #expect(LogEvent.layoutChanged(LayoutSettings(gapSize: 10, almostMaximizeRatio: 0.8)).message
            == "layout: gap 10, almost maximize 80%")
    }

    @Test("Launch, trust and quit lines keep the wording from Phases 0 and 2")
    func appLines() {
        #expect(LogEvent.launch(bundleID: LogToken("local.boalbert.kakel"), version: LogToken("0.1.0"), build: LogToken("1")).message
            == "launch: bundle local.boalbert.kakel, version 0.1.0 (1)")
        #expect(LogEvent.trust(true).message == "trusted: true")
        #expect(LogEvent.trust(true).category == "permission")
        #expect(LogEvent.quit.message == "quit")
        #expect(!LogEvent.quit.isError)
    }
}

/// Only bundle IDs and version numbers reach the log, never free text.
struct LogTokenTests {
    @Test("Bundle IDs and versions pass through")
    func validTokens() {
        #expect(LogToken("com.google.Chrome.canary").value == "com.google.Chrome.canary")
        #expect(LogToken("0.1.0").value == "0.1.0")
        #expect(LogToken("org.mozilla.firefox_beta-2").value == "org.mozilla.firefox_beta-2")
    }

    @Test("A window title cannot pass as a bundle ID")
    func titleIsRejected() {
        #expect(LogToken("Q3 salary review.xlsx") == .unknown)
        #expect(LogToken("Re: lunch?") == .unknown)
        #expect(LogToken("dokument_å") == .unknown)
    }

    @Test("Missing, empty or very long text becomes unknown")
    func emptyOrLong() {
        #expect(LogToken(nil) == .unknown)
        #expect(LogToken("") == .unknown)
        #expect(LogToken(String(repeating: "a", count: 129)) == .unknown)
    }
}

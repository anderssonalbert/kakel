import CoreGraphics
import KakelCore
import Testing

/// The log tells the user and the agent what each action did, in one line.
struct LogEventTests {
    private func report(resulting: CGRect, clamped: Bool = false) -> ActionReport {
        ActionReport(action: .leftHalf, bundleID: "com.apple.finder",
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

    @Test("A skipped action says why")
    func skipped() {
        #expect(LogEvent.skipped(.center, bundleID: nil, reason: .noWindow).message
            == "center app none skipped: no window")
        #expect(LogEvent.skipped(.restore, bundleID: "com.apple.Safari", reason: .noRestoreFrame).message
            == "restore app com.apple.Safari skipped: Kakel never moved this window")
    }

    @Test("A failed Accessibility call is logged as an error with its code")
    func axError() {
        let event = LogEvent.axError(.maximize, bundleID: "com.apple.Terminal", call: .setSize, code: -25204)
        #expect(event.isError)
        #expect(event.message == "maximize app com.apple.Terminal set size failed: AXError -25204")
    }

    @Test("Launch, trust and quit lines keep the wording from Phases 0 and 2")
    func appLines() {
        #expect(LogEvent.launch(bundleID: "local.boalbert.kakel", version: "0.1.0", build: "1").message
            == "launch: bundle local.boalbert.kakel, version 0.1.0 (1)")
        #expect(LogEvent.trust(true).message == "trusted: true")
        #expect(LogEvent.trust(true).category == "permission")
        #expect(LogEvent.quit.message == "quit")
        #expect(!LogEvent.quit.isError)
    }
}

/// Enhanced UI is turned back on after a move, except where it would hurt.
struct EnhancedUIPolicyTests {
    @Test("Most apps get Enhanced UI back after a move")
    func normalApp() {
        #expect(EnhancedUIPolicy.restoresAfterMove(bundleID: "com.apple.Safari", assistiveTechnologyOn: false))
        #expect(EnhancedUIPolicy.restoresAfterMove(bundleID: nil, assistiveTechnologyOn: false))
    }

    @Test("Chromium browsers stay without Enhanced UI, also their beta builds")
    func chromium() {
        #expect(!EnhancedUIPolicy.restoresAfterMove(bundleID: "com.google.Chrome", assistiveTechnologyOn: false))
        #expect(!EnhancedUIPolicy.restoresAfterMove(bundleID: "com.google.Chrome.canary", assistiveTechnologyOn: false))
        #expect(EnhancedUIPolicy.restoresAfterMove(bundleID: "com.google.Chromebook", assistiveTechnologyOn: false))
    }

    @Test("With VoiceOver on, Chromium browsers get Enhanced UI back too")
    func voiceOver() {
        #expect(EnhancedUIPolicy.restoresAfterMove(bundleID: "com.google.Chrome", assistiveTechnologyOn: true))
    }
}

/// The menu lists every action once, in groups.
struct MenuLayoutTests {
    @Test("Every action appears in the menu exactly once")
    func everyActionOnce() {
        let listed = MenuLayout.groups.flatMap { $0 }
        #expect(listed.count == WindowAction.allCases.count)
        #expect(Set(listed) == Set(WindowAction.allCases))
    }
}

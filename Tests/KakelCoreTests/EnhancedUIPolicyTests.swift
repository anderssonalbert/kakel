import KakelCore
import Testing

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

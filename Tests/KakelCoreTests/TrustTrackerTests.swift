import KakelCore
import Testing

/// The log shows the permission state at launch and each time it changes.
struct TrustTrackerTests {
    @Test("The state at launch is reported, also when Kakel is not trusted yet")
    func firstCheckIsReported() {
        var tracker = TrustTracker()
        #expect(tracker.update(false) == false)
        #expect(tracker.isTrusted == false)
    }

    @Test("Polling while nothing changes reports nothing")
    func sameStateIsQuiet() {
        var tracker = TrustTracker()
        _ = tracker.update(false)
        #expect(tracker.update(false) == nil)
        #expect(tracker.update(false) == nil)
    }

    @Test("Granting the permission is reported once")
    func grantIsReported() {
        var tracker = TrustTracker()
        _ = tracker.update(false)
        #expect(tracker.update(true) == true)
        #expect(tracker.update(true) == nil)
    }

    @Test("Removing the permission is reported")
    func revokeIsReported() {
        var tracker = TrustTracker()
        _ = tracker.update(true)
        #expect(tracker.update(false) == false)
    }
}

import CoreGraphics
import KakelCore
import Testing

/// A window moved to a larger display still gets its full size.
struct CrossDisplayRetryTests {
    private let target = CGSize(width: 1280, height: 1410)

    @Test("A window that arrives too small on the other display is written again")
    func tooSmallAfterMove() {
        #expect(CrossDisplayRetry.needsRetry(target: target, resulting: CGSize(width: 1028, height: 1290),
                                             movedAcrossDisplays: true, resizable: true))
    }

    @Test("A window that got its size is left alone")
    func rightSize() {
        #expect(!CrossDisplayRetry.needsRetry(target: target, resulting: CGSize(width: 1280.5, height: 1410),
                                              movedAcrossDisplays: true, resizable: true))
    }

    @Test("A move on the same display is never retried")
    func sameDisplay() {
        #expect(!CrossDisplayRetry.needsRetry(target: target, resulting: CGSize(width: 500, height: 500),
                                              movedAcrossDisplays: false, resizable: true))
    }

    @Test("A fixed-size window or an unreadable result is never retried")
    func fixedSizeOrUnreadable() {
        #expect(!CrossDisplayRetry.needsRetry(target: target, resulting: CGSize(width: 230, height: 408),
                                              movedAcrossDisplays: true, resizable: false))
        #expect(!CrossDisplayRetry.needsRetry(target: target, resulting: nil,
                                              movedAcrossDisplays: true, resizable: true))
    }

    @Test("Kakel tries twice more: at once, then after 25 ms")
    func twoRetries() {
        #expect(CrossDisplayRetry.delays == [0, 0.025])
    }
}

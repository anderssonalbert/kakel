import CoreGraphics
import KakelCore
import Testing

/// A window moved to another display ends up where Kakel put it, without
/// pointless extra writes. Accessibility coordinates.
struct CrossDisplayRetryTests {
    /// The laptop: visible 2056×1290, frame 2056×1329.
    private let laptop = ScreenInfo(frame: rect(0, 0, 2056, 1329), visibleFrame: rect(0, 39, 2056, 1290))
    /// Maximize on the external display, which is larger than the laptop.
    private let maximized = rect(2056, -342, 2560, 1410)

    private func retry(_ resulting: CGRect?, from source: ScreenInfo?, resizable: Bool = true) -> Bool {
        CrossDisplayRetry.needsRetry(target: maximized, resulting: resulting, sourceScreen: source, resizable: resizable)
    }

    @Test("A window held to the laptop's size on the larger display is written again")
    func limitedByOldDisplay() {
        #expect(retry(rect(2056, -342, 2056, 1290), from: laptop))
    }

    @Test("A window that got its frame is left alone")
    func rightFrame() {
        #expect(!retry(rect(2056.5, -342, 2560, 1409.5), from: laptop))
    }

    @Test("Terminal's character-grid rounding does not cause a retry")
    func gridRounding() {
        let terminalTarget = rect(3336, -342, 1280, 1410)
        #expect(!CrossDisplayRetry.needsRetry(target: terminalTarget, resulting: rect(3336, -342, 1278, 1405),
                                              sourceScreen: laptop, resizable: true))
    }

    @Test("A window macOS shifted during the move is written again")
    func shifted() {
        #expect(retry(rect(2056, -300, 2560, 1410), from: laptop))
    }

    @Test("A move on the same display is never retried")
    func sameDisplay() {
        #expect(!retry(rect(0, 0, 500, 500), from: nil))
    }

    @Test("A fixed-size window is retried only when it landed in the wrong place")
    func fixedSize() {
        #expect(!retry(rect(2056, -342, 230, 408), from: laptop, resizable: false))
        #expect(retry(rect(2100, -342, 230, 408), from: laptop, resizable: false))
    }

    @Test("An unreadable window is not retried")
    func unreadable() {
        #expect(!retry(nil, from: laptop))
    }
}

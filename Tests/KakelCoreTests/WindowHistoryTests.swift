import CoreGraphics
import KakelCore
import Testing

/// Restore puts the window back where it was before Kakel moved it.
struct WindowHistoryTests {
    private let original = rect(100, 100, 400, 300)
    private let leftHalf = rect(0, 0, 720, 876)
    private let maximized = rect(0, 0, 1440, 876)

    @Test("The first action saves the frame Restore goes back to")
    func firstActionSaves() {
        var history = WindowHistory<Int>()
        history.willApply(1, currentFrame: original)
        history.didApply(1, resultingFrame: leftHalf, pressed: .leftHalf, layout: .leftHalf)
        #expect(history.restoreFrame(1) == original)
    }

    @Test("A second action keeps the first saved frame")
    func secondActionKeepsFirst() {
        var history = WindowHistory<Int>()
        history.willApply(1, currentFrame: original)
        history.didApply(1, resultingFrame: leftHalf, pressed: .leftHalf, layout: .leftHalf)
        history.willApply(1, currentFrame: leftHalf)
        history.didApply(1, resultingFrame: maximized, pressed: .maximize, layout: .maximize)
        #expect(history.restoreFrame(1) == original)
    }

    @Test("A manual move between actions replaces the saved frame")
    func manualMoveReplaces() {
        let movedByHand = rect(300, 200, 500, 400)
        var history = WindowHistory<Int>()
        history.willApply(1, currentFrame: original)
        history.didApply(1, resultingFrame: leftHalf, pressed: .leftHalf, layout: .leftHalf)
        history.willApply(1, currentFrame: movedByHand)
        history.didApply(1, resultingFrame: leftHalf, pressed: .leftHalf, layout: .leftHalf)
        #expect(history.restoreFrame(1) == movedByHand)
    }

    @Test("Looking up the last action of a window Kakel never moved saves nothing, so Restore still beeps")
    func lookupSavesNothing() {
        var history = WindowHistory<Int>()
        #expect(history.lastAction(1, currentFrame: original) == nil)
        #expect(history.restoreFrame(1) == nil)
    }

    @Test("Restore on a window Kakel never moved gives nothing")
    func unknownWindow() {
        var history = WindowHistory<Int>()
        history.willApply(1, currentFrame: original)
        #expect(history.restoreFrame(2) == nil)
    }

    @Test("After a restore, the next action saves the restored frame again")
    func actionAfterRestore() {
        var history = WindowHistory<Int>()
        history.willApply(1, currentFrame: original)
        history.didApply(1, resultingFrame: leftHalf, pressed: .leftHalf, layout: .leftHalf)
        _ = history.restoreFrame(1)
        history.willApply(1, currentFrame: original)
        history.didApply(1, resultingFrame: maximized, pressed: .maximize, layout: .maximize)
        #expect(history.restoreFrame(1) == original)
    }

    @Test("Windows have separate histories")
    func separateWindows() {
        var history = WindowHistory<Int>()
        history.willApply(1, currentFrame: original)
        history.willApply(2, currentFrame: maximized)
        #expect(history.restoreFrame(1) == original)
        #expect(history.restoreFrame(2) == maximized)
    }

    @Test("A forgotten window has no restore frame")
    func forget() {
        var history = WindowHistory<Int>()
        history.willApply(1, currentFrame: original)
        history.forget(1)
        #expect(history.restoreFrame(1) == nil)
    }

    @Test("Beyond the limit, the window saved first is forgotten")
    func limit() {
        var history = WindowHistory<Int>(limit: 2)
        history.willApply(1, currentFrame: original)
        history.willApply(2, currentFrame: leftHalf)
        history.willApply(3, currentFrame: maximized)
        #expect(history.restoreFrame(1) == nil)
        #expect(history.restoreFrame(2) == leftHalf)
        #expect(history.restoreFrame(3) == maximized)
    }

    @Test("Moving a window again does not count against the limit twice")
    func repeatedWindowCountsOnce() {
        var history = WindowHistory<Int>(limit: 2)
        history.willApply(1, currentFrame: original)
        history.willApply(1, currentFrame: leftHalf)
        history.willApply(2, currentFrame: maximized)
        #expect(history.restoreFrame(1) == leftHalf)
        #expect(history.restoreFrame(2) == maximized)
    }

    /// A key that is not `Sendable`, like `AXUIElement` in the app.
    private final class WindowRef: Hashable {
        static func == (lhs: WindowRef, rhs: WindowRef) -> Bool { lhs === rhs }
        func hash(into hasher: inout Hasher) { hasher.combine(ObjectIdentifier(self)) }
    }

    @Test("Restore works with window references as keys")
    func nonSendableKey() {
        let window = WindowRef()
        var history = WindowHistory<WindowRef>()
        history.willApply(window, currentFrame: original)
        #expect(history.restoreFrame(window) == original)
    }
}

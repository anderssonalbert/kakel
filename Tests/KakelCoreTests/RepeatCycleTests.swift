import CoreGraphics
import KakelCore
import Testing

/// Pressing the same shortcut again cycles, as in the author's Rectangle (D14).
struct RepeatCycleTests {
    /// One window on the 1440×876 visible frame, pressed like the app does:
    /// read the history, place the window, record where it ended up.
    private struct Desk {
        var history = WindowHistory<Int>()
        var frame = rect(100, 100, 400, 300)
        var settings = LayoutSettings.standard

        mutating func press(_ action: WindowAction) -> CGRect {
            let last = history.lastAction(1, currentFrame: frame)
            let placement = LayoutEngine.place(action: action, windowFrame: frame, screen: TestScreens.small,
                                               allScreens: [TestScreens.small], settings: settings, last: last)!
            history.willApply(1, currentFrame: frame)
            frame = placement.rect
            history.didApply(1, resultingFrame: frame, pressed: action, layout: placement.layout)
            return frame
        }
    }

    @Test("Left Half pressed again goes ½ → ⅔ → ⅓ → ½")
    func leftHalfCycles() {
        var desk = Desk()
        #expect(desk.press(.leftHalf) == rect(0, 0, 720, 876))
        #expect(desk.press(.leftHalf) == rect(0, 0, 960, 876))
        #expect(desk.press(.leftHalf) == rect(0, 0, 480, 876))
        #expect(desk.press(.leftHalf) == rect(0, 0, 720, 876))
    }

    @Test("Right Half cycles and stays against the right edge")
    func rightHalfCycles() {
        var desk = Desk()
        _ = desk.press(.rightHalf)
        #expect(desk.press(.rightHalf) == rect(480, 0, 960, 876))
        #expect(desk.press(.rightHalf) == rect(960, 0, 480, 876))
    }

    @Test("Top Half cycles its height and stays at the top")
    func topHalfCycles() {
        var desk = Desk()
        _ = desk.press(.topHalf)
        #expect(desk.press(.topHalf) == rect(0, 292, 1440, 584))
    }

    @Test("A corner pressed again widens to ⅔, then narrows to ⅓, at half height")
    func cornerExpandsHorizontally() {
        var desk = Desk()
        #expect(desk.press(.topLeft) == rect(0, 438, 720, 438))
        #expect(desk.press(.topLeft) == rect(0, 438, 960, 438))
        #expect(desk.press(.topLeft) == rect(0, 438, 480, 438))
        var right = Desk()
        _ = right.press(.bottomRight)
        #expect(right.press(.bottomRight) == rect(480, 0, 960, 438))
    }

    @Test("First Third pressed again moves to the center third, then the last third, then back")
    func firstThirdMoves() {
        var desk = Desk()
        #expect(desk.press(.firstThird) == rect(0, 0, 480, 876))
        #expect(desk.press(.firstThird) == rect(480, 0, 480, 876))
        #expect(desk.press(.firstThird) == rect(960, 0, 480, 876))
        #expect(desk.press(.firstThird) == rect(0, 0, 480, 876))
    }

    @Test("Last Third pressed again moves to the center third, then the first third")
    func lastThirdMoves() {
        var desk = Desk()
        #expect(desk.press(.lastThird) == rect(960, 0, 480, 876))
        #expect(desk.press(.lastThird) == rect(480, 0, 480, 876))
        #expect(desk.press(.lastThird) == rect(0, 0, 480, 876))
    }

    @Test("First Two Thirds pressed again flips to the last two thirds and back")
    func twoThirdsFlip() {
        var desk = Desk()
        #expect(desk.press(.firstTwoThirds) == rect(0, 0, 960, 876))
        #expect(desk.press(.firstTwoThirds) == rect(480, 0, 960, 876))
        #expect(desk.press(.firstTwoThirds) == rect(0, 0, 960, 876))
    }

    @Test("Another action starts over at its first size")
    func otherActionStartsOver() {
        var desk = Desk()
        _ = desk.press(.leftHalf)
        _ = desk.press(.leftHalf)
        #expect(desk.press(.rightHalf) == rect(720, 0, 720, 876))
    }

    @Test("A window moved by hand starts over at ½")
    func movedWindowStartsOver() {
        var desk = Desk()
        _ = desk.press(.leftHalf)
        desk.frame = rect(50, 50, 700, 800)
        #expect(desk.press(.leftHalf) == rect(0, 0, 720, 876))
    }

    @Test("An app that rounds its frame by half a point keeps cycling")
    func roundingKeepsCycling() {
        var desk = Desk()
        _ = desk.press(.leftHalf)
        desk.frame = rect(0, 0.5, 720, 875.5)
        #expect(desk.press(.leftHalf) == rect(0, 0, 960, 876))
    }

    @Test("After Restore, the next press starts over at ½")
    func restoreStartsOver() {
        var desk = Desk()
        _ = desk.press(.leftHalf)
        desk.frame = desk.history.restoreFrame(1)!
        #expect(desk.press(.leftHalf) == rect(0, 0, 720, 876))
    }

    @Test("A cycled third gets the gaps of the place it lands in")
    func cycledThirdGaps() {
        var desk = Desk(settings: LayoutSettings(gapSize: 10))
        _ = desk.press(.firstThird)
        #expect(desk.press(.firstThird) == rect(485, 10, 470, 856))
    }

    @Test("Other actions give the same result when pressed again", arguments: [
        WindowAction.maximize, .almostMaximize, .center, .centerThird,
    ])
    func noCycle(action: WindowAction) {
        var desk = Desk()
        let first = desk.press(action)
        #expect(desk.press(action) == first)
    }
}

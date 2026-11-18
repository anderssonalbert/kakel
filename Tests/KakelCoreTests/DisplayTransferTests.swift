// Ported from Rectangle (MIT), RectangleTests/DisplayTransferTests.swift at commit 8ab33d0.
// All cases, rewritten for Swift Testing. See NOTICE.md.

import CoreGraphics
import KakelCore
import Testing

/// Next and Previous Display keep a window's spot on the new display.
struct DisplayTransferTests {
    /// A built-in display, and a larger external display to the right and lower down.
    private let laptop = rect(0, 0, 1512, 945)
    private let external = rect(1512, -235, 2560, 1415)
    /// A portrait display left of the laptop, for moves that change orientation.
    private let portrait = rect(-1440, -800, 1440, 2560)

    private func transfer(_ window: CGRect, from source: CGRect, to destination: CGRect,
                          edgeTolerance: CGFloat = 4) -> CGRect {
        DisplayTransfer.transferredRect(window: window, source: source, destination: destination,
                                        edgeTolerance: edgeTolerance).rect
    }

    private func expectRect(_ actual: CGRect, _ expected: CGRect,
                            sourceLocation: SourceLocation = #_sourceLocation) {
        let close = abs(actual.minX - expected.minX) < 0.001 && abs(actual.minY - expected.minY) < 0.001
            && abs(actual.width - expected.width) < 0.001 && abs(actual.height - expected.height) < 0.001
        #expect(close, "\(actual) != \(expected)", sourceLocation: sourceLocation)
    }

    // MARK: Against both edges: the window spans the destination

    @Test("A maximized window fills the larger display")
    func maximizedFillsLarger() {
        expectRect(transfer(laptop, from: laptop, to: external), external)
    }

    @Test("A maximized window fills the smaller display")
    func maximizedFillsSmaller() {
        expectRect(transfer(external, from: external, to: laptop), laptop)
    }

    @Test("The distance from the edges carries over, so gaps survive")
    func gapsSurvive() {
        let window = laptop.insetBy(dx: 10, dy: 10)
        expectRect(transfer(window, from: laptop, to: external, edgeTolerance: 14),
                   external.insetBy(dx: 10, dy: 10))
    }

    // MARK: Against one edge: same size, same edge

    @Test("A left half keeps its width and stays on the left")
    func leftHalf() {
        expectRect(transfer(rect(0, 0, 756, 945), from: laptop, to: external), rect(1512, -235, 756, 1415))
    }

    @Test("A right half keeps its width and stays on the right")
    func rightHalf() {
        expectRect(transfer(rect(756, 0, 756, 945), from: laptop, to: external), rect(3316, -235, 756, 1415))
    }

    @Test("A right half of the larger display stays on the right of the smaller one")
    func rightHalfToSmaller() {
        expectRect(transfer(rect(2792, -235, 1280, 1415), from: external, to: laptop), rect(232, 0, 1280, 945))
    }

    @Test("A quarter arrives in the same corner")
    func quarter() {
        expectRect(transfer(rect(756, 472.5, 756, 472.5), from: laptop, to: external),
                   rect(3316, 707.5, 756, 472.5))
    }

    @Test("A window hanging off the edge is brought back on")
    func hangingOff() {
        expectRect(transfer(rect(-200, 0, 500, 400), from: laptop, to: external), rect(1512, -235, 500, 400))
    }

    // MARK: Against neither edge: same size, same relative spot

    @Test("A centered window stays centered at the same size")
    func centered() {
        expectRect(transfer(rect(556, 300, 400, 345), from: laptop, to: external), rect(2592, 300, 400, 345))
    }

    @Test("A window in the right third arrives in the right third")
    func rightThird() {
        let window = rect(1000, 300, 400, 345)
        let moved = transfer(window, from: laptop, to: external)
        #expect(abs((moved.midX - external.minX) / external.width - (window.midX - laptop.minX) / laptop.width) < 0.001)
        #expect(moved.size == window.size)
    }

    @Test("The two axes are independent")
    func independentAxes() {
        expectRect(transfer(rect(0, 300, 400, 345), from: laptop, to: external), rect(1512, 300, 400, 345))
    }

    @Test("A window too large for the destination is cut down to fit")
    func tooLarge() {
        expectRect(transfer(rect(1612, -135, 2360, 1215), from: external, to: laptop), laptop)
    }

    // MARK: Against three edges, changing orientation: centered along the middle edge

    @Test("A left half moved to portrait is centered along the left edge")
    func leftHalfToPortrait() {
        expectRect(transfer(rect(1512, -235, 1280, 1415), from: external, to: portrait),
                   rect(-1440, -227.5, 1280, 1415))
    }

    @Test("A right half moved to portrait is centered along the right edge")
    func rightHalfToPortrait() {
        expectRect(transfer(rect(2792, -235, 1280, 1415), from: external, to: portrait),
                   rect(-1280, -227.5, 1280, 1415))
    }

    @Test("A top half moved to landscape is centered along the top edge")
    func topHalfToLandscape() {
        expectRect(transfer(rect(-1440, -800, 1440, 1280), from: portrait, to: external),
                   rect(2072, -235, 1440, 1280))
    }

    @Test("A bottom half moved to landscape is centered along the bottom edge")
    func bottomHalfToLandscape() {
        expectRect(transfer(rect(-1440, 480, 1440, 1280), from: portrait, to: external),
                   rect(2072, -100, 1440, 1280))
    }

    @Test("Centering along the middle edge keeps the gap against it")
    func centeringKeepsGap() {
        expectRect(transfer(rect(1522, -225, 1270, 1395), from: external, to: portrait, edgeTolerance: 14),
                   rect(-1430, -217.5, 1270, 1395))
    }

    @Test("A three-edge window too long to center still spans")
    func tooLongToCenter() {
        expectRect(transfer(rect(-1440, -800, 720, 2560), from: portrait, to: laptop), rect(0, 0, 720, 945))
    }

    @Test("A maximized window still fills a display of the other orientation")
    func maximizedAcrossOrientations() {
        expectRect(transfer(external, from: external, to: portrait), portrait)
        expectRect(transfer(portrait, from: portrait, to: laptop), laptop)
    }

    @Test("A window against only two opposite edges still spans across orientations")
    func twoOppositeEdges() {
        expectRect(transfer(rect(2200, -235, 1000, 1415), from: external, to: portrait),
                   rect(-1271.75, -800, 1000, 2560))
    }

    // MARK: Rectangle issue #1723 geometries

    @Test("A full-height right third stays against the right edge")
    func issue1723RightThird() {
        expectRect(transfer(rect(2000, 0, 1000, 2000), from: rect(0, 0, 3000, 2000), to: rect(0, 0, 1500, 1000)),
                   rect(500, 0, 1000, 1000))
    }

    @Test("A centered quarter keeps its size")
    func issue1723CenteredQuarter() {
        expectRect(transfer(rect(960, 360, 640, 720), from: rect(0, 0, 2560, 1440), to: rect(0, 0, 1280, 720)),
                   rect(320, 0, 640, 720))
    }

    @Test("An overflowing window is cut down to fit")
    func issue1723Overflow() {
        let destination = rect(0, 0, 500, 500)
        expectRect(transfer(rect(500, 0, 600, 1000), from: rect(0, 0, 1000, 1000), to: destination), destination)
    }

    // MARK: Edge cases

    @Test("Moving between identical displays leaves the window alone")
    func identicalDisplays() {
        for window in [laptop, rect(0, 0, 756, 945), rect(556, 300, 400, 345), rect(1000, 300, 400, 345)] {
            expectRect(transfer(window, from: laptop, to: laptop), window)
        }
    }

    @Test("An empty frame is left alone")
    func emptyFrame() {
        let window = rect(556, 300, 400, 345)
        expectRect(transfer(window, from: .zero, to: external), window)
        expectRect(transfer(window, from: laptop, to: .zero), window)
    }

    @Test("The result always fits on the destination")
    func alwaysFits() {
        let windows = [laptop, laptop.insetBy(dx: 10, dy: 10), rect(0, 0, 756, 945),
                       rect(756, 472.5, 756, 472.5), rect(-200, -100, 500, 400),
                       rect(1400, 800, 400, 345), rect(556, 300, 400, 345)]
        for window in windows {
            for (source, destination) in [(laptop, external), (external, laptop), (laptop, portrait), (portrait, laptop)] {
                let moved = transfer(window, from: source, to: destination)
                #expect(destination.insetBy(dx: -0.001, dy: -0.001).contains(moved), "\(moved) not on \(destination)")
            }
        }
    }
}

/// Next and Previous Display through the layout engine.
struct DisplayMoveTests {
    private let screens = [TestScreens.notch, TestScreens.external]

    private func move(_ action: WindowAction, _ window: CGRect, from screen: ScreenInfo,
                      gap: CGFloat = 0) -> CGRect? {
        LayoutEngine.place(action: action, windowFrame: window, screen: screen, allScreens: screens,
                               settings: LayoutSettings(gapSize: gap), last: nil)?.rect
    }

    @Test("A left-half window lands on the left half of the other display")
    func leftHalfStaysLeft() {
        #expect(move(.nextDisplay, rect(0, 0, 756, 944), from: TestScreens.notch) == rect(1512, -235, 756, 1415))
    }

    @Test("A maximized window stays maximized on the other display")
    func maximizedStaysMaximized() {
        #expect(move(.previousDisplay, TestScreens.external.visibleFrame, from: TestScreens.external)
            == TestScreens.notch.visibleFrame)
    }

    @Test("A maximized window with gaps keeps its gaps on the other display")
    func maximizedWithGaps() {
        let window = TestScreens.notch.visibleFrame.insetBy(dx: 10, dy: 10)
        #expect(move(.nextDisplay, window, from: TestScreens.notch, gap: 10)
            == TestScreens.external.visibleFrame.insetBy(dx: 10, dy: 10))
    }

    @Test("With one display, a display move does nothing")
    func oneDisplay() {
        let result = LayoutEngine.place(action: .nextDisplay, windowFrame: rect(0, 0, 100, 100),
                                            screen: TestScreens.small, allScreens: [TestScreens.small],
                                            settings: .standard, last: nil)?.rect
        #expect(result == nil)
    }
}

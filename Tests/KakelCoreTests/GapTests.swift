import CoreGraphics
import KakelCore
import Testing

/// Gaps: a full gap at the screen edges, half a gap where two windows meet.
struct GapTests {
    private let gap10 = LayoutSettings(gapSize: 10)

    private func layout(_ action: WindowAction, settings: LayoutSettings,
                        screen: ScreenInfo = TestScreens.small) -> CGRect? {
        LayoutEngine.place(action: action, windowFrame: rect(100, 100, 400, 300), screen: screen,
                               allScreens: [screen], settings: settings, last: nil)?.rect
    }

    @Test("With the gap set to 0, windows fill their area edge to edge", arguments: WindowAction.allCases)
    func gapZero(action: WindowAction) {
        #expect(layout(action, settings: LayoutSettings(gapSize: 0)) == layout(action, settings: .standard))
    }

    @Test("Left and right halves are one gap apart and a full gap from the edges")
    func halves() throws {
        let left = try #require(layout(.leftHalf, settings: gap10))
        let right = try #require(layout(.rightHalf, settings: gap10))
        #expect(left == rect(10, 10, 705, 856))
        #expect(right == rect(725, 10, 705, 856))
        #expect(right.minX - left.maxX == 10)
    }

    @Test("Top and bottom halves are one gap apart")
    func verticalHalves() throws {
        let top = try #require(layout(.topHalf, settings: gap10))
        let bottom = try #require(layout(.bottomHalf, settings: gap10))
        #expect(top == rect(10, 443, 1420, 423))
        #expect(bottom == rect(10, 10, 1420, 423))
        #expect(top.minY - bottom.maxY == 10)
    }

    @Test("Corners get half a gap on their two inner edges")
    func corners() {
        #expect(layout(.topLeft, settings: gap10) == rect(10, 443, 705, 423))
        #expect(layout(.bottomRight, settings: gap10) == rect(725, 10, 705, 423))
    }

    @Test("Thirds sit one gap apart")
    func thirds() throws {
        let first = try #require(layout(.firstThird, settings: gap10))
        let center = try #require(layout(.centerThird, settings: gap10))
        let last = try #require(layout(.lastThird, settings: gap10))
        #expect(first == rect(10, 10, 465, 856))
        #expect(center == rect(485, 10, 470, 856))
        #expect(last == rect(965, 10, 465, 856))
        #expect(center.minX - first.maxX == 10)
        #expect(last.minX - center.maxX == 10)
    }

    @Test("Portrait thirds share their top and bottom edges")
    func portraitThirds() throws {
        let first = try #require(layout(.firstThird, settings: gap10, screen: TestScreens.portrait))
        let center = try #require(layout(.centerThird, settings: gap10, screen: TestScreens.portrait))
        #expect(first.minX == 10)
        #expect(first.maxY == 2526)
        #expect(first.minY - center.maxY == 10)
    }

    @Test("Maximize keeps a full gap on every edge")
    func maximize() {
        #expect(layout(.maximize, settings: gap10) == rect(10, 10, 1420, 856))
    }

    @Test("A gap too large for the window is ignored, so the window stays on screen")
    func gapTooLarge() {
        let corner = rect(0, 438, 720, 438)
        #expect(Gaps.apply(corner, sharedEdges: [.bottom, .right], gap: 250) == corner)
    }

    @Test("Almost Maximize and Center ignore gaps", arguments: [WindowAction.almostMaximize, .center])
    func noGaps(action: WindowAction) {
        #expect(layout(action, settings: gap10) == layout(action, settings: .standard))
    }
}

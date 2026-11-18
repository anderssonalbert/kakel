import CoreGraphics
import KakelCore
import Testing

/// Where each action puts a window on one screen, without gaps.
struct LayoutEngineTests {
    private let window = rect(100, 100, 400, 300)

    private func layout(_ action: WindowAction, on screen: ScreenInfo,
                        window: CGRect? = nil, settings: LayoutSettings = .standard) -> CGRect? {
        LayoutEngine.place(action: action, windowFrame: window ?? self.window, screen: screen,
                               allScreens: [screen], settings: settings, last: nil)?.rect
    }

    /// Expected rects on the 1440×876 visible frame. Every action is listed.
    static let smallScreen: [WindowAction: CGRect?] = [
        .leftHalf: rect(0, 0, 720, 876),
        .rightHalf: rect(720, 0, 720, 876),
        .topHalf: rect(0, 438, 1440, 438),
        .bottomHalf: rect(0, 0, 1440, 438),
        .topLeft: rect(0, 438, 720, 438),
        .topRight: rect(720, 438, 720, 438),
        .bottomLeft: rect(0, 0, 720, 438),
        .bottomRight: rect(720, 0, 720, 438),
        .firstThird: rect(0, 0, 480, 876),
        .centerThird: rect(480, 0, 480, 876),
        .lastThird: rect(960, 0, 480, 876),
        .firstTwoThirds: rect(0, 0, 960, 876),
        .lastTwoThirds: rect(480, 0, 960, 876),
        .maximize: rect(0, 0, 1440, 876),
        .almostMaximize: rect(72, 44, 1296, 788),
        .center: rect(520, 288, 400, 300),
        .restore: nil,
        .nextDisplay: nil,
        .previousDisplay: nil,
    ]

    @Test("Every action is checked on the small screen")
    func everyActionIsCovered() {
        #expect(Set(Self.smallScreen.keys) == Set(WindowAction.allCases))
    }

    @Test("Each action puts the window where its name says (1440×900, menu bar)",
          arguments: WindowAction.allCases)
    func smallScreenLayout(action: WindowAction) {
        #expect(layout(action, on: TestScreens.small) == Self.smallScreen[action] ?? nil)
    }

    @Test("Each snap action fits the large landscape screen (2560×1415)")
    func largeScreenLayout() {
        let screen = TestScreens.large
        #expect(layout(.leftHalf, on: screen) == rect(0, 0, 1280, 1415))
        #expect(layout(.rightHalf, on: screen) == rect(1280, 0, 1280, 1415))
        #expect(layout(.topHalf, on: screen) == rect(0, 708, 2560, 707))
        #expect(layout(.bottomHalf, on: screen) == rect(0, 0, 2560, 707))
        #expect(layout(.topRight, on: screen) == rect(1280, 708, 1280, 707))
        #expect(layout(.firstThird, on: screen) == rect(0, 0, 853, 1415))
        #expect(layout(.centerThird, on: screen) == rect(853, 0, 854, 1415))
        #expect(layout(.lastThird, on: screen) == rect(1707, 0, 853, 1415))
        #expect(layout(.firstTwoThirds, on: screen) == rect(0, 0, 1706, 1415))
        #expect(layout(.lastTwoThirds, on: screen) == rect(854, 0, 1706, 1415))
        #expect(layout(.almostMaximize, on: screen) == rect(128, 71, 2304, 1274))
    }

    @Test("Thirds run top to bottom on a portrait screen")
    func portraitThirds() {
        let screen = TestScreens.portrait
        #expect(layout(.firstThird, on: screen) == rect(0, 1691, 1440, 845))
        #expect(layout(.centerThird, on: screen) == rect(0, 845, 1440, 846))
        #expect(layout(.lastThird, on: screen) == rect(0, 0, 1440, 845))
        #expect(layout(.firstTwoThirds, on: screen) == rect(0, 846, 1440, 1690))
        #expect(layout(.lastTwoThirds, on: screen) == rect(0, 0, 1440, 1690))
    }

    @Test("Halves stay halves on a portrait screen")
    func portraitHalves() {
        let screen = TestScreens.portrait
        #expect(layout(.leftHalf, on: screen) == rect(0, 0, 720, 2536))
        #expect(layout(.topHalf, on: screen) == rect(0, 1268, 1440, 1268))
    }

    @Test("Top actions stop under a notch-height menu bar")
    func notchMenuBar() {
        let screen = TestScreens.notch
        #expect(layout(.topHalf, on: screen) == rect(0, 472, 1512, 472))
        #expect(layout(.topLeft, on: screen)?.maxY == screen.visibleFrame.maxY)
        #expect(layout(.maximize, on: screen) == screen.visibleFrame)
    }

    @Test("Odd widths round down and still line up with the right edge")
    func oddWidth() throws {
        let screen = TestScreens.odd
        #expect(layout(.leftHalf, on: screen) == rect(0, 0, 720, 876))
        #expect(layout(.rightHalf, on: screen) == rect(721, 0, 720, 876))
        #expect(layout(.lastThird, on: screen) == rect(961, 0, 480, 876))
        #expect(layout(.centerThird, on: screen) == rect(480, 0, 481, 876))
        for action in [WindowAction.rightHalf, .topRight, .bottomRight, .lastThird, .lastTwoThirds] {
            let result = try #require(layout(action, on: screen))
            #expect(result.maxX == screen.visibleFrame.maxX, "\(action)")
        }
    }

    @Test("Actions use the screen's origin, also on a display left of or below the primary one")
    func offsetScreen() {
        let screen = TestScreens.external
        #expect(layout(.leftHalf, on: screen) == rect(1512, -235, 1280, 1415))
        #expect(layout(.bottomRight, on: screen) == rect(2792, -235, 1280, 707))
        #expect(layout(.center, on: screen) == rect(2592, 323, 400, 300))
    }

    @Test("A size setting out of range still gives a window on the screen")
    func settingsOutOfRange() {
        #expect(LayoutSettings(gapSize: 500, almostMaximizeRatio: 0).gapSize == 30)
        #expect(LayoutSettings(almostMaximizeRatio: 0).almostMaximizeRatio == 0.5)
        #expect(LayoutSettings(almostMaximizeRatio: 1.5).almostMaximizeRatio == 1.0)
        #expect(LayoutSettings(gapSize: -5, almostMaximizeRatio: .nan) == LayoutSettings())
        let huge = LayoutSettings(almostMaximizeRatio: 1.5)
        #expect(layout(.almostMaximize, on: TestScreens.small, settings: huge) == TestScreens.small.visibleFrame)
    }

    @Test("Almost Maximize follows the size setting")
    func almostMaximizeRatio() {
        let settings = LayoutSettings(almostMaximizeRatio: 0.8)
        #expect(layout(.almostMaximize, on: TestScreens.small, settings: settings) == rect(144, 88, 1152, 701))
    }
}

/// Center keeps the window's size unless it does not fit.
struct CenterTests {
    private func center(_ window: CGRect) -> CGRect? {
        LayoutEngine.place(action: .center, windowFrame: window, screen: TestScreens.small,
                               allScreens: [TestScreens.small], settings: .standard, last: nil)?.rect
    }

    @Test("A small window keeps its size and lands in the middle")
    func smallWindow() {
        #expect(center(rect(0, 0, 401, 301)) == rect(520, 288, 401, 301))
    }

    @Test("A window taller than the screen fills the height and is centered across")
    func tooTall() {
        #expect(center(rect(0, 0, 400, 1000)) == rect(520, 0, 400, 876))
    }

    @Test("A window too wide and too tall fills the visible frame")
    func tooLarge() {
        #expect(center(rect(-50, -50, 2000, 1000)) == TestScreens.small.visibleFrame)
    }
}

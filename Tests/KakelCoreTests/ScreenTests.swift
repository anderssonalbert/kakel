import CoreGraphics
import KakelCore
import Testing

/// Converting between Cocoa and Accessibility coordinates.
struct CoordinatesTests {
    @Test("A frame converted for the Accessibility API and back lands in the same place")
    func roundTrip() {
        let original = rect(100, 200, 300, 400)
        let flipped = Coordinates.flip(original, primaryMaxY: 982)
        #expect(flipped == rect(100, 382, 300, 400))
        #expect(Coordinates.flip(flipped, primaryMaxY: 982) == original)
    }

    @Test("A window on a display below the primary one gets the right Accessibility position")
    func negativeOrigin() {
        let external = TestScreens.external.frame
        let flipped = Coordinates.flip(external, primaryMaxY: 982)
        #expect(flipped == rect(1512, -198, 2560, 1415))
        #expect(Coordinates.flip(flipped, primaryMaxY: 982) == external)
    }
}

/// Which display a window is on, and the order of displays.
struct ScreenMathTests {
    private let left = ScreenInfo(frame: rect(0, 0, 1000, 800), visibleFrame: rect(0, 0, 1000, 780))
    private let right = ScreenInfo(frame: rect(1000, 0, 1000, 800), visibleFrame: rect(1000, 0, 1000, 800))

    @Test("A window fully inside a screen is on that screen")
    func fullyInside() {
        #expect(ScreenMath.screenContaining(rect(1100, 100, 300, 300), in: [left, right]) == right)
    }

    @Test("A window split 70/30 is on the screen with the larger part")
    func split() {
        #expect(ScreenMath.screenContaining(rect(300, 100, 1000, 300), in: [left, right]) == left)
        #expect(ScreenMath.screenContaining(rect(700, 100, 1000, 300), in: [left, right]) == right)
    }

    @Test("A window outside every screen counts as on the first screen")
    func outside() {
        #expect(ScreenMath.screenContaining(rect(5000, 5000, 100, 100), in: [right, left]) == right)
        #expect(ScreenMath.screenContaining(rect(0, 0, 10, 10), in: []) == nil)
    }

    @Test("A frame on no screen belongs to no screen, so it is not a display move")
    func overlappingNone() {
        #expect(ScreenMath.screenOverlapping(rect(5000, 5000, 100, 100), in: [left, right]) == nil)
        #expect(ScreenMath.screenOverlapping(rect(700, 100, 1000, 300), in: [left, right]) == right)
    }

    @Test("Two screens: next and previous both give the other one")
    func twoScreens() {
        #expect(ScreenMath.next(after: left, in: [right, left]) == right)
        #expect(ScreenMath.previous(before: left, in: [right, left]) == right)
        #expect(ScreenMath.next(after: right, in: [right, left]) == left)
    }

    @Test("Three screens side by side go left to right and wrap around")
    func threeSideBySide() {
        let third = ScreenInfo(frame: rect(2000, 0, 1000, 800), visibleFrame: rect(2000, 0, 1000, 800))
        let screens = [third, left, right]
        #expect(ScreenMath.ordered(screens) == [left, right, third])
        #expect(ScreenMath.next(after: right, in: screens) == third)
        #expect(ScreenMath.next(after: third, in: screens) == left)
        #expect(ScreenMath.previous(before: left, in: screens) == third)
    }

    @Test("A screen stacked above another comes first")
    func stackedAbove() {
        let above = ScreenInfo(frame: rect(0, 800, 1000, 800), visibleFrame: rect(0, 800, 1000, 800))
        #expect(ScreenMath.ordered([left, right, above]) == [above, left, right])
        #expect(ScreenMath.next(after: above, in: [left, right, above]) == left)
    }

    @Test("With one display, Next and Previous Display have nowhere to go")
    func oneScreen() {
        #expect(ScreenMath.next(after: left, in: [left]) == nil)
        #expect(ScreenMath.previous(before: left, in: [left]) == nil)
    }
}

/// Moving a window back onto the screen after a resize that did not fit.
/// Accessibility coordinates (y down).
struct ClampTests {
    private let screen = rect(0, 25, 1440, 875)

    @Test("A window inside the screen stays where it is")
    func inside() {
        #expect(Clamp.constrained(rect(100, 100, 400, 300), to: screen, gap: 10) == rect(100, 100, 400, 300))
    }

    @Test("A window past the right edge moves left and keeps one gap")
    func pastRight() {
        #expect(Clamp.constrained(rect(1200, 100, 400, 300), to: screen, gap: 10) == rect(1030, 100, 400, 300))
    }

    @Test("A window past the left edge moves to the edge")
    func pastLeft() {
        #expect(Clamp.constrained(rect(-50, 100, 400, 300), to: screen, gap: 10) == rect(0, 100, 400, 300))
    }

    @Test("A window past the bottom edge moves up against it")
    func pastBottom() {
        #expect(Clamp.constrained(rect(100, 700, 400, 300), to: screen, gap: 10) == rect(100, 600, 400, 300))
    }

    @Test("A window taller than the screen keeps its title bar below the menu bar")
    func tooTall() {
        #expect(Clamp.constrained(rect(100, 300, 400, 1000), to: screen, gap: 10) == rect(100, 25, 400, 1000))
    }

    @Test("A window wider than the screen keeps its left edge on the screen")
    func tooWide() {
        #expect(Clamp.constrained(rect(100, 100, 1600, 300), to: screen, gap: 10) == rect(0, 100, 1600, 300))
    }

    @Test("A window half a point past the edge is left alone")
    func withinTolerance() {
        #expect(Clamp.correction(for: rect(100, 600.5, 400, 300), on: screen, gap: 0) == nil)
        #expect(Clamp.correction(for: rect(100, 100, 400, 300), on: screen, gap: 10) == nil)
    }

    @Test("A window clearly past the edge gets a correction")
    func beyondTolerance() {
        #expect(Clamp.correction(for: rect(1200, 100, 400, 300), on: screen, gap: 10) == rect(1030, 100, 400, 300))
    }

    @Test("A window above the top edge moves down and keeps one gap")
    func pastTop() {
        #expect(Clamp.constrained(rect(100, 0, 400, 300), to: screen, gap: 10) == rect(100, 35, 400, 300))
    }
}

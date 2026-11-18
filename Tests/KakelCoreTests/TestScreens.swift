import CoreGraphics
import KakelCore

/// Shorter rect literals for the tests.
func rect(_ x: CGFloat, _ y: CGFloat, _ width: CGFloat, _ height: CGFloat) -> CGRect {
    CGRect(x: x, y: y, width: width, height: height)
}

/// Screens used across the tests. Each has a menu bar, so `visibleFrame` is
/// lower than `frame`. Cocoa coordinates.
enum TestScreens {
    /// 1440×900 with a 24 pt menu bar: visible 1440×876.
    static let small = ScreenInfo(frame: rect(0, 0, 1440, 900), visibleFrame: rect(0, 0, 1440, 876))
    /// 2560×1440 with a 25 pt menu bar: visible 2560×1415.
    static let large = ScreenInfo(frame: rect(0, 0, 2560, 1440), visibleFrame: rect(0, 0, 2560, 1415))
    /// Portrait 1440×2560 with a 24 pt menu bar: visible 1440×2536.
    static let portrait = ScreenInfo(frame: rect(0, 0, 1440, 2560), visibleFrame: rect(0, 0, 1440, 2536))
    /// A MacBook with a notch: 1512×982, menu bar 38 pt, visible 1512×944.
    static let notch = ScreenInfo(frame: rect(0, 0, 1512, 982), visibleFrame: rect(0, 0, 1512, 944))
    /// Odd width, for `floor` and edge alignment: visible 1441×876.
    static let odd = ScreenInfo(frame: rect(0, 0, 1441, 900), visibleFrame: rect(0, 0, 1441, 876))
    /// A secondary display right of `notch` and lower down, no menu bar.
    static let external = ScreenInfo(frame: rect(1512, -235, 2560, 1415), visibleFrame: rect(1512, -235, 2560, 1415))
}

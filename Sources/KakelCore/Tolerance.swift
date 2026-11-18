import CoreGraphics

/// How far a window edge may be from where Kakel put it and still count as there.
/// Apps round their frames, so a point of difference is normal. One value for the
/// match check, the clamp and the cross-display retry, so they always agree.
public enum Tolerance {
    public static let frame: CGFloat = 1
}

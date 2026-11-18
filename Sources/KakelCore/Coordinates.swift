// Ported from Rectangle (MIT), Rectangle/Utilities/CGExtension.swift
// (`screenFlipped(primaryScreenMaxY:)`) at commit 8ab33d0. See NOTICE.md.

import CoreGraphics

/// Conversion between Cocoa and Accessibility coordinates (DECISIONS D8).
///
/// Cocoa: origin at the bottom-left of the primary display, y up.
/// Accessibility: origin at the top-left of the primary display, y down.
/// The same function converts both ways.
public enum Coordinates {
    /// `primaryMaxY` is `NSScreen.screens[0].frame.maxY`. Never use `NSScreen.main`.
    public static func flip(_ rect: CGRect, primaryMaxY: CGFloat) -> CGRect {
        guard !rect.isNull else { return rect }
        return CGRect(x: rect.minX, y: primaryMaxY - rect.maxY, width: rect.width, height: rect.height)
    }
}

// Ported from Rectangle (MIT), Rectangle/WindowCalculation/DisplayTransfer.swift at commit 8ab33d0.
// Changes: the contact edges use Cocoa names (the vertical start edge is `bottom`;
// Rectangle calls it `top`), and the tolerance is always passed in. See NOTICE.md.

import CoreGraphics

/// Places a window on another display so it keeps its spot (DECISIONS D11).
///
/// Each axis is worked out on its own:
/// - Against both edges: the window spans the destination on that axis.
///   A maximized window stays maximized, a left half stays full height.
/// - Against one edge: the window keeps its size and stays against that edge.
/// - Against neither: the window keeps its size and its center keeps the same relative spot.
///
/// A window larger than the destination is cut down to fit. The distance from an
/// edge is carried over, so gaps survive the move.
///
/// A window against three edges (a left or top half) that moves between a landscape
/// and a portrait display keeps its size and is centered along its middle edge.
public enum DisplayTransfer {
    /// `edgeTolerance` is how far a window edge can be from the screen edge and still
    /// count as against it. Kakel uses `4 + gapSize`.
    public static func transferredRect(window: CGRect, source: CGRect, destination: CGRect,
                                       edgeTolerance: CGFloat) -> (rect: CGRect, sharedEdges: Edges) {
        guard source.width > 0, source.height > 0, destination.width > 0, destination.height > 0 else {
            return (window, [])
        }

        var horizontal = transfer(window: (window.minX, window.width),
                                  source: (source.minX, source.width),
                                  destination: (destination.minX, destination.width),
                                  edgeTolerance: edgeTolerance)
        var vertical = transfer(window: (window.minY, window.height),
                                source: (source.minY, source.height),
                                destination: (destination.minY, destination.height),
                                edgeTolerance: edgeTolerance)

        if changesOrientation(from: source, to: destination) {
            if horizontal.contact == .both, vertical.contact.isOneEdge {
                horizontal.span = centered(length: window.width, on: horizontal.span,
                                           destination: (destination.minX, destination.width))
            } else if vertical.contact == .both, horizontal.contact.isOneEdge {
                vertical.span = centered(length: window.height, on: vertical.span,
                                         destination: (destination.minY, destination.height))
            }
        }

        let rect = CGRect(x: horizontal.span.origin, y: vertical.span.origin,
                          width: horizontal.span.length, height: vertical.span.length)
        return (rect, edges(horizontal: horizontal.contact, vertical: vertical.contact))
    }

    private typealias Span = (origin: CGFloat, length: CGFloat)

    private enum Contact {
        case neither, start, end, both

        var isOneEdge: Bool { self == .start || self == .end }
    }

    /// Landscape to portrait or back. A square display is neither.
    private static func changesOrientation(from source: CGRect, to destination: CGRect) -> Bool {
        (source.width > source.height && destination.height > destination.width)
            || (source.height > source.width && destination.width > destination.height)
    }

    private static func centered(length: CGFloat, on spanned: Span, destination: Span) -> Span {
        guard length < spanned.length else { return spanned }
        return (destination.origin + (destination.length - length) / 2, length)
    }

    private static func transfer(window: Span, source: Span, destination: Span,
                                 edgeTolerance: CGFloat) -> (span: Span, contact: Contact) {
        // A window hanging off the screen has a negative inset, which counts as against that edge.
        let startInset = window.origin - source.origin
        let endInset = (source.origin + source.length) - (window.origin + window.length)
        let againstStart = startInset <= edgeTolerance
        let againstEnd = endInset <= edgeTolerance

        if againstStart, againstEnd {
            let start = clamp(startInset, 0, destination.length / 2)
            let end = clamp(endInset, 0, destination.length / 2)
            return ((destination.origin + start, destination.length - start - end), .both)
        }

        let length = min(window.length, destination.length)
        let slack = destination.length - length

        if againstStart {
            return ((destination.origin + clamp(startInset, 0, slack), length), .start)
        }
        if againstEnd {
            return ((destination.origin + destination.length - length - clamp(endInset, 0, slack), length), .end)
        }

        let centerFraction = (window.origin + window.length / 2 - source.origin) / source.length
        let origin = destination.origin + centerFraction * destination.length - length / 2
        return ((clamp(origin, destination.origin, destination.origin + slack), length), .neither)
    }

    private static func clamp(_ value: CGFloat, _ lowerBound: CGFloat, _ upperBound: CGFloat) -> CGFloat {
        min(max(value, lowerBound), upperBound)
    }

    private static func edges(horizontal: Contact, vertical: Contact) -> Edges {
        var edges: Edges = []
        switch horizontal {
        case .start: edges.insert(.left)
        case .end: edges.insert(.right)
        case .both: edges.formUnion([.left, .right])
        case .neither: break
        }
        switch vertical {
        case .start: edges.insert(.bottom)
        case .end: edges.insert(.top)
        case .both: edges.formUnion([.top, .bottom])
        case .neither: break
        }
        return edges
    }
}

// Logic ported from Rectangle (MIT), Rectangle/Managers/WindowManager.swift
// (`reconcileHistory`, `restore`) and Rectangle/WindowAction/WindowHistory.swift
// (`recordAction`) at commit 8ab33d0. See NOTICE.md.

import CoreGraphics

/// What Kakel remembers per window: where Restore puts it (D13), and the last
/// action, for size cycling (D14).
///
/// The app keys it by the window's `AXUIElement`. Tests use any `Hashable`.
/// History lives in memory only and is lost when Kakel quits. It keeps at most
/// `limit` windows and drops the window that was saved first, so closed windows
/// do not pile up while Kakel runs for days.
public struct WindowHistory<Key: Hashable> {
    private struct Placed {
        /// The frame Kakel last gave the window.
        let frame: CGRect
        let last: LastAction
    }

    /// The frame to restore, per window.
    private var restoreFrames: [Key: CGRect] = [:]
    /// Kakel's last action, per window. Gone when the window moved since.
    private var placed: [Key: Placed] = [:]
    /// Keys in the order they were first saved, oldest first.
    private var order: [Key] = []
    public let limit: Int

    public init(limit: Int = 100) {
        self.limit = max(1, limit)
    }

    /// Kakel's last action on this window, or `nil` when there is none or the window
    /// moved since. Changes nothing, so a skipped action leaves the history alone.
    /// A moved window starts cycling over.
    public func lastAction(_ key: Key, currentFrame: CGRect) -> LastAction? {
        guard let placed = placed[key], Self.isSame(placed.frame, currentFrame) else { return nil }
        return placed.last
    }

    /// Call before an action moves the window, once the action will run. Saves
    /// `currentFrame` as the restore frame when the window has none yet, or when it
    /// moved since Kakel last placed it.
    public mutating func willApply(_ key: Key, currentFrame: CGRect) {
        let movedByOthers = placed[key].map { !Self.isSame($0.frame, currentFrame) } ?? true
        if movedByOthers {
            placed[key] = nil
        }
        if restoreFrames[key] == nil {
            order.append(key)
            dropOldest()
        }
        if restoreFrames[key] == nil || movedByOthers {
            restoreFrames[key] = currentFrame
        }
    }

    /// The same frame within `Tolerance.frame`, so an app that rounds its frame by a
    /// point still counts as not moved.
    private static func isSame(_ lhs: CGRect, _ rhs: CGRect) -> Bool {
        abs(lhs.minX - rhs.minX) <= Tolerance.frame && abs(lhs.minY - rhs.minY) <= Tolerance.frame
            && abs(lhs.width - rhs.width) <= Tolerance.frame && abs(lhs.height - rhs.height) <= Tolerance.frame
    }

    /// Call after an action, with the frame read back from the window. `pressed` is
    /// the action the user chose; `layout` is the shape Kakel used.
    public mutating func didApply(_ key: Key, resultingFrame: CGRect,
                                  pressed: WindowAction, layout: WindowAction) {
        let count: Int
        if let last = placed[key]?.last, last.pressed == pressed {
            count = last.count + 1
        } else {
            count = 1
        }
        placed[key] = Placed(frame: resultingFrame,
                             last: LastAction(pressed: pressed, layout: layout, count: count))
    }

    /// The frame Restore puts the window at, or `nil` when Kakel never moved it.
    /// Kakel then forgets its last action, so the next action saves a new restore
    /// frame and starts cycling over.
    public mutating func restoreFrame(_ key: Key) -> CGRect? {
        placed[key] = nil
        return restoreFrames[key]
    }

    /// Drops everything about one window, for example when it closes.
    public mutating func forget(_ key: Key) {
        restoreFrames[key] = nil
        placed[key] = nil
        order.removeAll { $0 == key }
    }

    private mutating func dropOldest() {
        while order.count > limit {
            let oldest = order.removeFirst()
            restoreFrames[oldest] = nil
            placed[oldest] = nil
        }
    }
}

/// Sendable only when the key is. `AXUIElement` is not, and the app keeps the
/// history on the main actor.
extension WindowHistory: Sendable where Key: Sendable {}

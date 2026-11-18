// Logic ported from Rectangle (MIT), Rectangle/Managers/WindowManager.swift
// (`reconcileHistory`, `restore`) at commit 8ab33d0. See NOTICE.md.

import CoreGraphics

/// Where Restore puts a window (DECISIONS D13).
///
/// The app keys it by the window's `AXUIElement`. Tests use any `Hashable`.
/// History lives in memory only and is lost when Kakel quits. It keeps at most
/// `limit` windows and drops the window that was saved first, so closed windows
/// do not pile up while Kakel runs for days.
public struct RestoreHistory<Key: Hashable> {
    /// The frame to restore, per window.
    private var restoreFrames: [Key: CGRect] = [:]
    /// The frame Kakel last gave the window, per window.
    private var placedFrames: [Key: CGRect] = [:]
    /// Keys in the order they were first saved, oldest first.
    private var order: [Key] = []
    public let limit: Int

    public init(limit: Int = 100) {
        self.limit = max(1, limit)
    }

    /// Call before an action moves the window. Saves `currentFrame` as the restore
    /// frame when the window has none yet, or when it moved since Kakel last placed it.
    public mutating func willApply(_ key: Key, currentFrame: CGRect) {
        let movedByOthers = placedFrames[key] != currentFrame
        if movedByOthers {
            placedFrames[key] = nil
        }
        if restoreFrames[key] == nil {
            order.append(key)
            dropOldest()
        }
        if restoreFrames[key] == nil || movedByOthers {
            restoreFrames[key] = currentFrame
        }
    }

    private mutating func dropOldest() {
        while order.count > limit {
            let oldest = order.removeFirst()
            restoreFrames[oldest] = nil
            placedFrames[oldest] = nil
        }
    }

    /// Call after an action, with the frame read back from the window.
    public mutating func didApply(_ key: Key, resultingFrame: CGRect) {
        placedFrames[key] = resultingFrame
    }

    /// The frame Restore puts the window at, or `nil` when Kakel never moved it.
    /// Kakel then forgets where it last placed the window, so the next action
    /// saves a new restore frame.
    public mutating func restoreFrame(_ key: Key) -> CGRect? {
        placedFrames[key] = nil
        return restoreFrames[key]
    }

    /// Drops everything about one window, for example when it closes.
    public mutating func forget(_ key: Key) {
        restoreFrames[key] = nil
        placedFrames[key] = nil
        order.removeAll { $0 == key }
    }
}

/// Sendable only when the key is. `AXUIElement` is not, and the app keeps the
/// history on the main actor.
extension RestoreHistory: Sendable where Key: Sendable {}

// Ported from Clip (the author's app), Sources/ClipApp/Settings/SettingsComponents.swift.

import AppKit
import SwiftUI

extension View {
    /// Shows a scrollbar whenever the content does not fit, and hides it when it does.
    ///
    /// Why: with the default "overlay" scroller style, macOS hides scrollbars until
    /// you scroll, so you cannot see that a page has more content. SwiftUI has no
    /// switch for this. This sets the window's scroll views to the classic
    /// ("legacy") style with auto-hiding, which shows the bar only when needed.
    func alwaysShowScrollerWhenNeeded() -> some View {
        background(LegacyScrollerSetter())
    }
}

private struct LegacyScrollerSetter: NSViewRepresentable {
    func makeNSView(context: Context) -> LegacyScrollerView { LegacyScrollerView() }
    /// Nothing to do on SwiftUI updates: the style is set when the view joins its
    /// window and when the system scroller preference changes.
    func updateNSView(_ view: LegacyScrollerView, context: Context) {}
}

/// Finds every scroll view in its window and switches it to legacy scrollers.
/// Re-applies when the system scroller preference changes, because AppKit then
/// resets the style.
final class LegacyScrollerView: NSView {
    nonisolated(unsafe) private var observer: NSObjectProtocol?

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        scheduleApply()
        if observer == nil, window != nil {
            observer = NotificationCenter.default.addObserver(
                forName: NSScroller.preferredScrollerStyleDidChangeNotification,
                object: nil,
                queue: .main
            ) { [weak self] _ in
                MainActor.assumeIsolated { self?.scheduleApply() }
            }
        }
    }

    deinit {
        if let observer {
            NotificationCenter.default.removeObserver(observer)
        }
    }

    /// Waits one run loop turn, so SwiftUI has created the scroll views.
    func scheduleApply() {
        DispatchQueue.main.async { [weak self] in
            MainActor.assumeIsolated { self?.apply() }
        }
    }

    private func apply() {
        guard let root = window?.contentView else { return }
        for scrollView in Self.scrollViews(in: root) {
            scrollView.scrollerStyle = .legacy
            scrollView.hasVerticalScroller = true
            scrollView.autohidesScrollers = true
        }
    }

    private static func scrollViews(in view: NSView) -> [NSScrollView] {
        var found: [NSScrollView] = []
        if let scrollView = view as? NSScrollView {
            found.append(scrollView)
        }
        for subview in view.subviews {
            found += scrollViews(in: subview)
        }
        return found
    }
}

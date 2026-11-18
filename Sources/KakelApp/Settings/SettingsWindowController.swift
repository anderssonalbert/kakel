// Ported from Clip (the author's app), Sources/ClipApp/Settings/SettingsWindowController.swift.

import AppKit
import SwiftUI

/// The settings window, in the style of System Settings (D17): an AppKit split view
/// with a sidebar on the left and grouped SwiftUI pages on the right.
///
/// The sidebar width is measured from its own content, so it fits the longest
/// label at any font size. The divider cannot be dragged.
final class SettingsWindowController {
    private let window: NSWindow
    private let navigation = SettingsNavigation()
    private let recorder = ShortcutRecorder()
    private let status = SettingsStatus()
    /// Refreshes `status` every 2 s, only while the window is visible.
    /// A timer, not `Task.sleep` (FINDINGS, "Surprises").
    private var refreshTimer: Timer?
    private var closeObserver: NSObjectProtocol?

    /// The detail side never gets narrower than this, so text does not wrap letter by letter.
    static let detailMinWidth: CGFloat = 540
    static let height: CGFloat = 640
    static let minHeight: CGFloat = 400

    init(permission: AXPermission, layout: SettingsStore) {
        let sidebarWidth = Self.measureSidebarWidth()
        let sidebar = NSHostingController(rootView: SettingsSidebar(navigation: navigation))
        let detail = NSHostingController(rootView: SettingsDetail(navigation: navigation, recorder: recorder,
                                                                  status: status, permission: permission,
                                                                  layout: layout))
        // The split view sets the sizes. The hosting controllers must not resize the window.
        sidebar.sizingOptions = []
        detail.sizingOptions = []
        let split = SettingsSplitViewController(
            sidebar: sidebar,
            detail: detail,
            sidebarWidth: sidebarWidth,
            detailMinWidth: Self.detailMinWidth
        )

        window = NSWindow(contentViewController: split)
        window.styleMask = [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView]
        window.toolbar = NSToolbar(identifier: "KakelSettings")
        window.toolbarStyle = .unified
        window.titlebarSeparatorStyle = .none
        window.title = navigation.selection.title
        window.isReleasedWhenClosed = false
        window.contentMinSize = NSSize(width: sidebarWidth + Self.detailMinWidth, height: Self.minHeight)
        window.setContentSize(NSSize(width: sidebarWidth + Self.detailMinWidth + 40, height: Self.height))
        window.center()
        window.setFrameAutosaveName("KakelSettings")
        recorder.window = window

        navigation.onSelect = { [weak window] pane in
            window?.title = pane.title
        }
        closeObserver = NotificationCenter.default.addObserver(
            forName: NSWindow.willCloseNotification, object: window, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.stopRefreshing() }
        }
    }

    /// Brings the window to the front, also when macOS refuses to activate Kakel.
    ///
    /// Since macOS 14, `NSApp.activate()` is cooperative and may be refused, so the
    /// window could open behind the app you work in. `orderFrontRegardless` fixes
    /// that (verified in Clip).
    func show() {
        startRefreshing()
        NSApp.activate()
        window.makeKeyAndOrderFront(nil)
        window.orderFrontRegardless()
    }

    private func startRefreshing() {
        status.refresh()
        guard refreshTimer == nil else { return }
        let timer = Timer(timeInterval: 2, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.status.refresh() }
        }
        timer.tolerance = 0.5
        RunLoop.main.add(timer, forMode: .common)
        refreshTimer = timer
    }

    private func stopRefreshing() {
        refreshTimer?.invalidate()
        refreshTimer = nil
    }

    /// Renders the sidebar rows off screen and returns their natural width.
    private static func measureSidebarWidth() -> CGFloat {
        let content = SidebarContent(selection: .general, select: { _ in }).fixedSize()
        return ceil(NSHostingView(rootView: content).fittingSize.width)
    }
}

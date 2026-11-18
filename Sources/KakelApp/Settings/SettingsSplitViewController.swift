// Ported from Clip (the author's app), Sources/ClipApp/Settings/SettingsWindowController.swift.

import AppKit
import SwiftUI

/// Split view with a fixed-width sidebar that cannot be resized or collapsed.
///
/// Why AppKit and not SwiftUI's `NavigationSplitView`: inside an
/// `NSHostingController` window, `NavigationSplitView` ignored
/// `navigationSplitViewColumnWidth`, including min = max (tested 2026-11-17,
/// macOS 26.6). The user could still drag the divider, and the detail side
/// could be squeezed until text wrapped letter by letter.
/// `NSSplitViewController` enforces `minimumThickness` and `maximumThickness`,
/// and lets us remove the divider's drag area. The pages themselves stay SwiftUI.
/// Before you switch back to `NavigationSplitView`, check that both problems are gone.
final class SettingsSplitViewController: NSSplitViewController {
    init(sidebar: NSViewController, detail: NSViewController, sidebarWidth: CGFloat, detailMinWidth: CGFloat) {
        super.init(nibName: nil, bundle: nil)

        if let hosting = sidebar as? NSHostingController<SettingsSidebar> {
            hosting.sizingOptions = []
        }
        if let hosting = detail as? NSHostingController<SettingsDetail> {
            hosting.sizingOptions = []
        }

        let sidebarItem = NSSplitViewItem(sidebarWithViewController: sidebar)
        sidebarItem.canCollapse = false
        sidebarItem.minimumThickness = sidebarWidth
        sidebarItem.maximumThickness = sidebarWidth
        sidebarItem.holdingPriority = .defaultHigh
        sidebarItem.titlebarSeparatorStyle = .none

        let detailItem = NSSplitViewItem(viewController: detail)
        detailItem.minimumThickness = detailMinWidth
        // The split view sets its own separator and overrides the window's setting.
        detailItem.titlebarSeparatorStyle = .none

        addSplitViewItem(sidebarItem)
        addSplitViewItem(detailItem)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not used")
    }

    /// No drag area on the divider.
    override func splitView(
        _ splitView: NSSplitView,
        effectiveRect proposedEffectiveRect: NSRect,
        forDrawnRect drawnRect: NSRect,
        ofDividerAt dividerIndex: Int
    ) -> NSRect {
        .zero
    }

    /// Belt and braces: the divider stays where the sidebar width puts it.
    override func splitView(_ splitView: NSSplitView, constrainSplitPosition proposedPosition: CGFloat, ofSubviewAt dividerIndex: Int) -> CGFloat {
        splitViewItems.first?.minimumThickness ?? proposedPosition
    }
}

import AppKit

/// The menu bar icon and its menu (DECISIONS D2). A left click opens the menu.
///
/// The menu is built each time it opens, and again by `refresh()` when the
/// permission changes, so the warning lines come and go without a relaunch,
/// also while the menu is open.
final class StatusItemController: NSObject, NSMenuDelegate {
    static let permissionWarning = "Kakel needs Accessibility access"

    private let statusItem: NSStatusItem
    private let menu = NSMenu()

    /// Called just before the menu is built, for example to check the permission.
    var onMenuWillOpen: (() -> Void)?
    /// When this returns true, the menu starts with the permission warning and
    /// "Open Accessibility Settings…".
    var permissionMissing: (() -> Bool)?
    var openAccessibilitySettings: (() -> Void)?

    override init() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        super.init()
        statusItem.button?.image = NSImage(systemSymbolName: "square.grid.2x2", accessibilityDescription: "Kakel")
        menu.autoenablesItems = false
        menu.delegate = self
        statusItem.menu = menu
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        onMenuWillOpen?()
        rebuildMenu()
    }

    /// Builds the menu again. An open menu shows the change at once.
    func refresh() {
        rebuildMenu()
    }

    private func rebuildMenu() {
        menu.removeAllItems()

        if permissionMissing?() == true {
            let warning = NSMenuItem(title: Self.permissionWarning, action: nil, keyEquivalent: "")
            warning.isEnabled = false
            menu.addItem(warning)
            let settings = NSMenuItem(title: "Open Accessibility Settings…",
                                      action: #selector(openSettings), keyEquivalent: "")
            settings.target = self
            menu.addItem(settings)
            menu.addItem(.separator())
        }

        menu.addItem(NSMenuItem(title: "Quit Kakel", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))
    }

    @objc private func openSettings() {
        openAccessibilitySettings?()
    }
}

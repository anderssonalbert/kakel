import AppKit

/// The menu bar icon and its menu (DECISIONS D2). A left click opens the menu.
///
/// The menu is built again each time it opens, so warning lines appear and
/// disappear without a relaunch.
final class StatusItemController: NSObject, NSMenuDelegate {
    private let statusItem: NSStatusItem
    private let menu = NSMenu()

    /// Called just before the menu is built, for example to check the permission.
    var onMenuWillOpen: (() -> Void)?
    /// Warning lines at the top of the menu.
    var warnings: (() -> [String])?
    /// When this returns true, the menu shows "Open Accessibility Settings…".
    var permissionMissing: (() -> Bool)?
    var openAccessibilitySettings: (() -> Void)?

    override init() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        super.init()
        statusItem.button?.image = NSImage(systemSymbolName: "square.grid.2x2", accessibilityDescription: "Kakel")
        menu.delegate = self
        statusItem.menu = menu
        rebuildMenu()
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        onMenuWillOpen?()
        rebuildMenu()
    }

    private func rebuildMenu() {
        menu.removeAllItems()
        menu.autoenablesItems = false

        let lines = warnings?() ?? []
        for line in lines {
            let item = NSMenuItem(title: line, action: nil, keyEquivalent: "")
            item.isEnabled = false
            menu.addItem(item)
        }
        let showsSettingsItem = permissionMissing?() ?? false
        if showsSettingsItem {
            let item = NSMenuItem(title: "Open Accessibility Settings…",
                                  action: #selector(openSettings), keyEquivalent: "")
            item.target = self
            menu.addItem(item)
        }
        if !lines.isEmpty || showsSettingsItem {
            menu.addItem(.separator())
        }

        menu.addItem(NSMenuItem(title: "Quit Kakel", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))
    }

    @objc private func openSettings() {
        openAccessibilitySettings?()
    }
}

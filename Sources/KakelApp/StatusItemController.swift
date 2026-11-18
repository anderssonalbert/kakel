import AppKit
import KakelCore

/// The menu bar icon and its menu (DECISIONS D2). A left click opens the menu.
///
/// The menu is built each time it opens, and again by `refresh()` when the
/// permission changes, so the warning lines come and go without a relaunch,
/// also while the menu is open.
///
/// A status item menu does not make Kakel the active app. Kakel still records
/// the front app when the menu opens, and the actions run on that app (R6).
final class StatusItemController: NSObject, NSMenuDelegate {
    static let permissionWarning = "Kakel needs Accessibility access"

    private let statusItem: NSStatusItem
    private let menu = NSMenu()
    /// The app in front when the menu opened.
    private var targetApp: NSRunningApplication?

    /// Called just before the menu is built, for example to check the permission.
    var onMenuWillOpen: (() -> Void)?
    /// When this returns true, the menu starts with the permission warning and
    /// "Open Accessibility Settings…", and the actions are disabled.
    var permissionMissing: (() -> Bool)?
    var openAccessibilitySettings: (() -> Void)?
    /// Runs an action on the app that was in front when the menu opened.
    var onAction: ((WindowAction, NSRunningApplication?) -> Void)?

    override init() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        super.init()
        statusItem.button?.image = NSImage(systemSymbolName: "square.grid.2x2", accessibilityDescription: "Kakel")
        menu.autoenablesItems = false
        menu.delegate = self
        statusItem.menu = menu
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        targetApp = NSWorkspace.shared.frontmostApplication
        onMenuWillOpen?()
        rebuildMenu()
    }

    /// Builds the menu again. An open menu shows the change at once.
    func refresh() {
        rebuildMenu()
    }

    private func rebuildMenu() {
        menu.removeAllItems()

        let missing = permissionMissing?() == true
        if missing {
            let warning = NSMenuItem(title: Self.permissionWarning, action: nil, keyEquivalent: "")
            warning.isEnabled = false
            menu.addItem(warning)
            let settings = NSMenuItem(title: "Open Accessibility Settings…",
                                      action: #selector(openSettings), keyEquivalent: "")
            settings.target = self
            menu.addItem(settings)
            menu.addItem(.separator())
        }

        for group in MenuLayout.groups {
            for action in group {
                let item = NSMenuItem(title: action.title, action: #selector(runAction(_:)), keyEquivalent: "")
                item.target = self
                item.representedObject = action.rawValue
                item.isEnabled = !missing
                menu.addItem(item)
            }
            menu.addItem(.separator())
        }

        let settings = NSMenuItem(title: "Settings…", action: nil, keyEquivalent: "")
        settings.isEnabled = false
        menu.addItem(settings)
        menu.addItem(.separator())
        menu.addItem(NSMenuItem(title: "Quit Kakel", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))
    }

    @objc private func runAction(_ sender: NSMenuItem) {
        guard let raw = sender.representedObject as? String, let action = WindowAction(rawValue: raw) else { return }
        onAction?(action, targetApp)
    }

    @objc private func openSettings() {
        openAccessibilitySettings?()
    }
}

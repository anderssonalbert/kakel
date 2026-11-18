import AppKit
import KakelCore
import KeyboardShortcuts

/// The menu bar icon and its menu (DECISIONS D2). A left click opens the menu.
///
/// The menu is built each time it opens, and again by `refresh()` when the
/// permission changes, so the warning lines come and go without a relaunch,
/// also while the menu is open.
///
/// A status item menu does not make Kakel the active app. Kakel still records
/// the front app when the menu opens, and the actions run on that app (R6).
/// While the menu is open, all hotkeys are off: a hotkey pressed then would
/// otherwise fire after the menu closes (R8).
final class StatusItemController: NSObject, NSMenuDelegate {
    static let permissionWarning = "Kakel needs Accessibility access"

    private let statusItem: NSStatusItem
    private let menu = NSMenu()
    /// The app in front when the menu opened.
    private var targetApp: NSRunningApplication?
    /// Made once. Each shows its action's shortcut and follows changes to it.
    private lazy var actionItems: [WindowAction: NSMenuItem] = makeActionItems()

    /// Called just before the menu is built, for example to check the permission.
    var onMenuWillOpen: (() -> Void)?
    /// When this returns true, the menu starts with the permission warning and
    /// "Open Accessibility Settings…", and the actions are disabled.
    var permissionMissing: (() -> Bool)?
    var openAccessibilitySettings: (() -> Void)?
    /// More warning lines, for example shortcuts that two actions share.
    var warnings: (() -> [String])?
    /// Runs an action on the app that was in front when the menu opened.
    var onAction: ((WindowAction, NSRunningApplication?) -> Void)?
    var onSettings: (() -> Void)?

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

    func menuWillOpen(_ menu: NSMenu) {
        KeyboardShortcuts.isEnabled = false
    }

    func menuDidClose(_ menu: NSMenu) {
        KeyboardShortcuts.isEnabled = true
    }

    /// Builds the menu again. An open menu shows the change at once.
    func refresh() {
        rebuildMenu()
    }

    private func rebuildMenu() {
        menu.removeAllItems()

        let missing = permissionMissing?() == true
        var lines = missing ? [Self.permissionWarning] : []
        lines += warnings?() ?? []
        for line in lines {
            let warning = NSMenuItem(title: line, action: nil, keyEquivalent: "")
            warning.isEnabled = false
            menu.addItem(warning)
        }
        if missing {
            let settings = NSMenuItem(title: "Open Accessibility Settings…",
                                      action: #selector(openAccessibility), keyEquivalent: "")
            settings.target = self
            menu.addItem(settings)
        }
        if !lines.isEmpty {
            menu.addItem(.separator())
        }

        for group in MenuLayout.groups {
            for action in group {
                guard let item = actionItems[action] else { continue }
                item.isEnabled = !missing
                menu.addItem(item)
            }
            menu.addItem(.separator())
        }

        let settings = NSMenuItem(title: "Settings…", action: #selector(openSettings), keyEquivalent: "")
        settings.target = self
        menu.addItem(settings)
        menu.addItem(.separator())
        menu.addItem(NSMenuItem(title: "Quit Kakel", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))
    }

    private func makeActionItems() -> [WindowAction: NSMenuItem] {
        var items: [WindowAction: NSMenuItem] = [:]
        for action in WindowAction.allCases {
            let item = NSMenuItem(title: action.title, action: #selector(runAction(_:)), keyEquivalent: "")
            item.target = self
            item.representedObject = action.rawValue
            item.setShortcut(for: Shortcuts.name(action))
            items[action] = item
        }
        return items
    }

    @objc private func runAction(_ sender: NSMenuItem) {
        guard let raw = sender.representedObject as? String, let action = WindowAction(rawValue: raw) else { return }
        onAction?(action, targetApp)
    }

    @objc private func openAccessibility() {
        openAccessibilitySettings?()
    }

    @objc private func openSettings() {
        onSettings?()
    }
}

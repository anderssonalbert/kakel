import AppKit

/// The menu bar icon and its menu (DECISIONS D2). A left click opens the menu.
final class StatusItemController: NSObject {
    private let statusItem: NSStatusItem

    override init() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        super.init()
        statusItem.button?.image = NSImage(systemSymbolName: "square.grid.2x2", accessibilityDescription: "Kakel")
        statusItem.menu = buildMenu()
    }

    private func buildMenu() -> NSMenu {
        let menu = NSMenu()
        menu.addItem(NSMenuItem(title: "Quit Kakel", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))
        return menu
    }
}

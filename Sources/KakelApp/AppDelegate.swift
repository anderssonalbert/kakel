import AppKit
import KakelCore

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusController: StatusItemController?
    private let permission = AXPermission()
    private let executor = ActionExecutor()
    private let layout = SettingsStore()
    private lazy var settingsWindow = SettingsWindowController(permission: permission, layout: layout)
    private var hotkeysBound = false

    func applicationDidFinishLaunching(_ notification: Notification) {
        let info = Bundle.main.infoDictionary
        Log.write(.launch(bundleID: LogToken(Log.subsystem),
                          version: LogToken(info?["CFBundleShortVersionString"] as? String),
                          build: LogToken(info?["CFBundleVersion"] as? String)))
        AXWindow.configureTimeout()
        executor.settings = { [layout] in layout.settings }
        logDuplicateShortcuts()

        let status = StatusItemController()
        status.onMenuWillOpen = { [weak self] in self?.permission.check() }
        status.permissionMissing = { [weak self] in self?.permission.isTrusted == false }
        status.openAccessibilitySettings = { [weak self] in self?.permission.openSettings() }
        status.warnings = { Self.duplicateWarnings() }
        status.onAction = { [weak self] action, app in self?.executor.run(action, in: app) }
        status.onSettings = { [weak self] in self?.settingsWindow.show() }
        statusController = status

        permission.onChange = { [weak self, weak status] trusted in
            status?.refresh()
            if trusted { self?.bindHotkeys() }
        }
        permission.start()
    }

    func applicationWillTerminate(_ notification: Notification) {
        Log.write(.quit)
    }

    /// Hotkeys start working once Kakel is trusted (DECISIONS section 4). Bound once:
    /// a later loss of the permission makes actions log an error, not crash.
    private func bindHotkeys() {
        guard !hotkeysBound else { return }
        hotkeysBound = true
        Shortcuts.bind { [weak self] action in
            self?.executor.run(action, in: NSWorkspace.shared.frontmostApplication)
        }
    }

    /// One menu line per shortcut that two or more actions share (PLAN Phase 4).
    private static func duplicateWarnings() -> [String] {
        ShortcutRules.duplicates(in: Shortcuts.assigned).map(ShortcutRules.warning)
    }

    private func logDuplicateShortcuts() {
        for group in ShortcutRules.duplicates(in: Shortcuts.assigned) {
            Log.write(.duplicateShortcut(group))
        }
    }
}

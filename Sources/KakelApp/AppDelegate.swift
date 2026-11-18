import AppKit
import KakelCore

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusController: StatusItemController?
    private let permission = AXPermission()
    private let executor = ActionExecutor()

    func applicationDidFinishLaunching(_ notification: Notification) {
        let info = Bundle.main.infoDictionary
        Log.write(.launch(bundleID: LogToken(Log.subsystem),
                          version: LogToken(info?["CFBundleShortVersionString"] as? String),
                          build: LogToken(info?["CFBundleVersion"] as? String)))
        AXWindow.configureTimeout()

        let status = StatusItemController()
        status.onMenuWillOpen = { [weak self] in self?.permission.check() }
        status.permissionMissing = { [weak self] in self?.permission.isTrusted == false }
        status.openAccessibilitySettings = { [weak self] in self?.permission.openSettings() }
        status.onAction = { [weak self] action, app in self?.executor.run(action, in: app) }
        statusController = status

        permission.onChange = { [weak status] _ in status?.refresh() }
        permission.start()
    }

    func applicationWillTerminate(_ notification: Notification) {
        Log.write(.quit)
    }
}

import AppKit

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusController: StatusItemController?
    private let permission = AXPermission()
    private let executor = ActionExecutor()

    func applicationDidFinishLaunching(_ notification: Notification) {
        let info = Bundle.main.infoDictionary
        Log.write(.launch(bundleID: Log.subsystem,
                          version: info?["CFBundleShortVersionString"] as? String ?? "?",
                          build: info?["CFBundleVersion"] as? String ?? "?"))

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

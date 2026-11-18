import AppKit

final class AppDelegate: NSObject, NSApplicationDelegate {
    private let log = Log(category: "app")
    private var statusController: StatusItemController?
    private let permission = AXPermission()

    func applicationDidFinishLaunching(_ notification: Notification) {
        let info = Bundle.main.infoDictionary
        let version = info?["CFBundleShortVersionString"] as? String ?? "?"
        let build = info?["CFBundleVersion"] as? String ?? "?"
        log.info("launch: bundle \(Log.subsystem), version \(version) (\(build))")

        let status = StatusItemController()
        status.onMenuWillOpen = { [weak self] in self?.permission.check() }
        status.warnings = { [weak self] in
            self?.permission.isTrusted == false ? ["Kakel needs Accessibility access"] : []
        }
        status.permissionMissing = { [weak self] in self?.permission.isTrusted == false }
        status.openAccessibilitySettings = { [weak self] in self?.permission.openSettings() }
        statusController = status

        permission.start()
    }

    func applicationWillTerminate(_ notification: Notification) {
        log.info("quit")
    }
}

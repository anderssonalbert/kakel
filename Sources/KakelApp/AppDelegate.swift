import AppKit

final class AppDelegate: NSObject, NSApplicationDelegate {
    private let log = Log(category: "app")
    private var statusController: StatusItemController?

    func applicationDidFinishLaunching(_ notification: Notification) {
        let info = Bundle.main.infoDictionary
        let version = info?["CFBundleShortVersionString"] as? String ?? "?"
        let build = info?["CFBundleVersion"] as? String ?? "?"
        log.info("launch: bundle \(Log.subsystem), version \(version) (\(build))")

        statusController = StatusItemController()
    }

    func applicationWillTerminate(_ notification: Notification) {
        log.info("quit")
    }
}

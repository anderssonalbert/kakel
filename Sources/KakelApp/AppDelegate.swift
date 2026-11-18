import AppKit
import KeyboardShortcuts

final class AppDelegate: NSObject, NSApplicationDelegate {
    private let log = Log(category: "app")
    private var statusController: StatusItemController?

    func applicationDidFinishLaunching(_ notification: Notification) {
        let info = Bundle.main.infoDictionary
        let version = info?["CFBundleShortVersionString"] as? String ?? "?"
        let build = info?["CFBundleVersion"] as? String ?? "?"
        log.info("launch: bundle \(Log.subsystem), version \(version) (\(build))")

        checkResourceBundle()
        statusController = StatusItemController()
    }

    func applicationWillTerminate(_ notification: Notification) {
        log.info("quit")
    }

    /// Temporary check (PLAN Phase 0, R17): the recorder's init loads a localized
    /// string through `Bundle.module`. A missing resource bundle stops Kakel here,
    /// at launch. Remove this check in Phase 4.
    private func checkResourceBundle() {
        _ = KeyboardShortcuts.RecorderCocoa(for: KeyboardShortcuts.Name("resourceBundleCheck"))
        log.info("resource bundle check: KeyboardShortcuts strings loaded")
    }
}

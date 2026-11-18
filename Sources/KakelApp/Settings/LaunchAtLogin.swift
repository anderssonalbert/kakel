// Adapted from Clip (the author's app), Sources/ClipApp/Settings/LaunchAtLogin.swift.

import KakelCore
import ServiceManagement

/// Launch at login with `SMAppService.mainApp` (DECISIONS D16). Reads the real
/// status from macOS each time, so the page never shows a stale value.
enum LaunchAtLogin {
    static var state: LoginItemState {
        switch SMAppService.mainApp.status {
        case .enabled: .enabled
        case .requiresApproval: .requiresApproval
        case .notFound: .notFound
        case .notRegistered: .off
        @unknown default: .off
        }
    }

    /// Returns an error message, or `nil` on success.
    static func set(_ enabled: Bool) -> String? {
        do {
            if enabled {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
            Log.write(.loginItem(state))
            return nil
        } catch {
            let code = (error as NSError).code
            Log.write(.loginItemFailed(code: code))
            return "Could not change the login item (error \(code))."
        }
    }

    /// System Settings → General → Login Items, where the user approves Kakel.
    static func openLoginItems() {
        SMAppService.openSystemSettingsLoginItems()
    }
}

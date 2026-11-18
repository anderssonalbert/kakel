// Pattern from Clip (the author's app), Sources/ClipApp/Settings/SettingsView.swift (`SettingsStatus`).

import KakelCore
import Observation

/// Live state on the General page. Refreshed while the settings window is open.
@Observable
final class SettingsStatus {
    var trusted = false
    var loginItem: LoginItemState = .off

    @ObservationIgnored private let permission: AXPermission

    init(permission: AXPermission) {
        self.permission = permission
    }

    func refresh() {
        permission.check()
        trusted = permission.isTrusted
        loginItem = LaunchAtLogin.state
    }

    func openAccessibilitySettings() {
        permission.openSettings()
    }
}

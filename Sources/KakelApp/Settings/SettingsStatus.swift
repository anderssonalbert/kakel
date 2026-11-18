// Pattern from Clip (the author's app), Sources/ClipApp/Settings/SettingsView.swift (`SettingsStatus`).

import KakelCore
import Observation

/// Launch at login as the General page shows it. `SettingsWindowController`
/// refreshes it every 2 s while the window is visible, because macOS sends no
/// notice when the user approves Kakel in Login Items. The Accessibility state comes
/// from `AXPermission`, which polls on its own.
@Observable
final class SettingsStatus {
    private(set) var loginItem: LoginItemState = .off
    /// The last failed change. Cleared when the state changes.
    var loginError: String?

    func refresh() {
        let state = LaunchAtLogin.state
        // Assign only on a change, so the page does not redraw every 2 s.
        guard state != loginItem else { return }
        loginItem = state
        loginError = nil
    }
}

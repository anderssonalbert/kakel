// Pattern from Clip (the author's app), Sources/ClipApp/Settings/GeneralPage.swift.

import KakelCore
import SwiftUI

/// Settings → General: launch at login and the Accessibility permission (PLAN Phase 6).
struct GeneralPage: View {
    let status: SettingsStatus
    let permission: AXPermission

    var body: some View {
        Form {
            Section {
                PageHeader(pane: .general, description: "Start Kakel at login, and check its permission.")
            }

            Section("Login") {
                Toggle(isOn: loginBinding) {
                    Text("Launch at login")
                    Text(status.loginItem.detail)
                }
                if status.loginItem == .requiresApproval {
                    HStack {
                        Spacer()
                        Button("Open Login Items…") { LaunchAtLogin.openLoginItems() }
                    }
                }
                if let loginError = status.loginError {
                    Text(loginError)
                        .font(.callout)
                        .foregroundStyle(.red)
                }
            }

            Section("Permissions") {
                StatusRow(
                    title: "Accessibility",
                    detail: permission.isTrusted
                        ? "Allowed. Kakel can move and resize windows."
                        : "Not allowed. Kakel cannot move windows until you allow it.",
                    isOK: permission.isTrusted
                ) {
                    if !permission.isTrusted {
                        Button("Open Accessibility Settings…") { permission.openSettings() }
                    }
                }
            }
        }
        .formStyle(.grouped)
    }

    private var loginBinding: Binding<Bool> {
        Binding(
            get: { status.loginItem.isRequested },
            set: { on in
                let error = LaunchAtLogin.set(on)
                status.refresh()
                status.loginError = error
            }
        )
    }
}

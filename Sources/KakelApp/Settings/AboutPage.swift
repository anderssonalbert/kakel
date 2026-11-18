// Pattern from Clip (the author's app), Sources/ClipApp/Settings/AboutPage.swift.

import SwiftUI

/// Settings → About: version, privacy facts and the Rectangle credit. No links.
struct AboutPage: View {
    var body: some View {
        Form {
            Section {
                VStack(spacing: 8) {
                    IconTile(symbol: "square.grid.2x2.fill", color: .accentColor, size: 64)
                    Text("Kakel")
                        .font(.title.weight(.semibold))
                    Text("Version \(version)")
                        .foregroundStyle(.secondary)
                    Text("Moves and resizes windows with keyboard shortcuts.")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
            }

            Section("Privacy") {
                SettingRow(title: "One permission", subtitle: "Accessibility only. No input monitoring, no screen recording.") {
                    Image(systemName: "lock.fill").foregroundStyle(.secondary)
                }
                SettingRow(title: "No network access", subtitle: "Kakel has no network code.") {
                    Image(systemName: "network.slash").foregroundStyle(.secondary)
                }
                SettingRow(title: "No window titles in logs", subtitle: "The log holds actions, app IDs and frames only.") {
                    Image(systemName: "doc.text.magnifyingglass").foregroundStyle(.secondary)
                }
            }

            Section {
                Text("Window layout math ported from Rectangle by Ryan Hanson (MIT License). Shortcuts by KeyboardShortcuts by Sindre Sorhus (MIT License).")
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
    }

    private var version: String {
        let info = Bundle.main.infoDictionary
        let short = info?["CFBundleShortVersionString"] as? String ?? "?"
        let build = info?["CFBundleVersion"] as? String ?? "?"
        return "\(short) (\(build))"
    }
}

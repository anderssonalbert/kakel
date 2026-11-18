// Pattern from Clip (the author's app), Sources/ClipApp/Settings/SettingsView.swift.

import SwiftUI

/// The settings pages, in sidebar order (D17). Phase 6 adds General, Layout and About.
enum SettingsPane: String, CaseIterable, Identifiable {
    case shortcuts

    var id: String { rawValue }

    var title: String {
        switch self {
        case .shortcuts: "Shortcuts"
        }
    }

    var symbol: String {
        switch self {
        case .shortcuts: "keyboard.fill"
        }
    }

    var color: Color {
        switch self {
        case .shortcuts: .blue
        }
    }

    /// Sidebar groups, as in System Settings.
    static let groups: [[SettingsPane]] = [[.shortcuts]]
}

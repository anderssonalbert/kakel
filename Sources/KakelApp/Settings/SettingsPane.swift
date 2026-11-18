// Pattern from Clip (the author's app), Sources/ClipApp/Settings/SettingsView.swift.

import SwiftUI

/// The settings pages, in sidebar order (D17).
enum SettingsPane: String, CaseIterable, Identifiable {
    case general, shortcuts, layout, about

    var id: String { rawValue }

    var title: String {
        switch self {
        case .general: "General"
        case .shortcuts: "Shortcuts"
        case .layout: "Layout"
        case .about: "About"
        }
    }

    var symbol: String {
        switch self {
        case .general: "gearshape.fill"
        case .shortcuts: "keyboard.fill"
        case .layout: "rectangle.split.2x2.fill"
        case .about: "info"
        }
    }

    var color: Color {
        switch self {
        case .general: .gray
        case .shortcuts: .blue
        case .layout: .orange
        case .about: .gray
        }
    }

    /// Sidebar groups, as in System Settings.
    static let groups: [[SettingsPane]] = [[.general, .shortcuts, .layout], [.about]]
}

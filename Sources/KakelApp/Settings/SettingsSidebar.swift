// Ported from Clip (the author's app), Sources/ClipApp/Settings/SettingsView.swift
// (`SettingsSidebar`, `SidebarContent`), without the badges.

import SwiftUI

/// The sidebar: the page list.
struct SettingsSidebar: View {
    let navigation: SettingsNavigation

    var body: some View {
        ScrollView {
            SidebarContent(selection: navigation.selection, select: { navigation.selection = $0 })
                .padding(.top, 8)
        }
        .alwaysShowScrollerWhenNeeded()
    }
}

/// The page list. The window controller also renders it off screen to measure
/// the sidebar width, so the sidebar always fits its longest label.
struct SidebarContent: View {
    let selection: SettingsPane
    let select: (SettingsPane) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            ForEach(Array(SettingsPane.groups.enumerated()), id: \.offset) { _, group in
                ForEach(group) { row($0) }
                Spacer().frame(height: 10)
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 4)
    }

    private func row(_ pane: SettingsPane) -> some View {
        let selected = selection == pane
        return Button { select(pane) } label: {
            HStack(spacing: 8) {
                IconTile(symbol: pane.symbol, color: pane.color)
                Text(pane.title)
                    .lineLimit(1)
                    .fixedSize()
                Spacer(minLength: 8)
            }
            .padding(.horizontal, 8)
            .frame(height: 30)
            .foregroundStyle(selected ? AnyShapeStyle(.white) : AnyShapeStyle(.primary))
            .background(selected ? AnyShapeStyle(Color.accentColor) : AnyShapeStyle(Color.clear),
                        in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        // No keyboard focus ring: the accent highlight already shows the selection.
        .focusEffectDisabled()
    }
}

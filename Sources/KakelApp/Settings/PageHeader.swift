// Ported from Clip (the author's app), Sources/ClipApp/Settings/SettingsComponents.swift.

import SwiftUI

/// The large header at the top of a settings page: tile, title and description.
struct PageHeader: View {
    let pane: SettingsPane
    let description: String

    var body: some View {
        VStack(spacing: 8) {
            IconTile(symbol: pane.symbol, color: pane.color, size: 56)
            Text(pane.title)
                .font(.title2.weight(.semibold))
            Text(description)
                .font(.callout)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
    }
}

// Ported from Clip (the author's app), Sources/ClipApp/Settings/SettingsView.swift (`SettingsDetail`).

import SwiftUI

/// The right side: the selected page.
struct SettingsDetail: View {
    let navigation: SettingsNavigation
    let recorder: ShortcutRecorder

    var body: some View {
        page(navigation.selection)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .alwaysShowScrollerWhenNeeded()
            // macOS 26 draws a hard line where scrolled content meets the title bar.
            // System Settings uses the soft fade instead.
            .scrollEdgeEffectStyle(.soft, for: .top)
    }

    @ViewBuilder
    private func page(_ pane: SettingsPane) -> some View {
        switch pane {
        case .shortcuts: ShortcutsPage(recorder: recorder)
        }
    }
}

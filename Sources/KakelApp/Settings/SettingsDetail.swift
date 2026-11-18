// Ported from Clip (the author's app), Sources/ClipApp/Settings/SettingsView.swift (`SettingsDetail`).

import Combine
import SwiftUI

/// The right side: the selected page.
struct SettingsDetail: View {
    let navigation: SettingsNavigation
    let recorder: ShortcutRecorder
    let status: SettingsStatus
    let layout: LayoutStore

    /// Refreshes the General page's live state while the window is open.
    /// A timer, not `Task.sleep` (FINDINGS, "Surprises").
    private let refreshTimer = Timer.publish(every: 2, on: .main, in: .common).autoconnect()

    var body: some View {
        page(navigation.selection)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .alwaysShowScrollerWhenNeeded()
            // macOS 26 draws a hard line where scrolled content meets the title bar.
            // System Settings uses the soft fade instead.
            .scrollEdgeEffectStyle(.soft, for: .top)
            .onAppear { status.refresh() }
            .onReceive(refreshTimer) { _ in status.refresh() }
    }

    @ViewBuilder
    private func page(_ pane: SettingsPane) -> some View {
        switch pane {
        case .general: GeneralPage(status: status)
        case .shortcuts: ShortcutsPage(recorder: recorder)
        case .layout: LayoutPage(store: layout)
        case .about: AboutPage()
        }
    }
}

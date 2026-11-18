import KakelCore
import SwiftUI

/// Settings → Shortcuts: one recorder per action, grouped like the menu (PLAN Phase 4).
struct ShortcutsPage: View {
    let recorder: ShortcutRecorder

    var body: some View {
        Form {
            Section {
                PageHeader(pane: .shortcuts,
                           description: "Click a shortcut, then press the new keys. Escape cancels.")
            }

            ForEach(Array(MenuLayout.groups.enumerated()), id: \.offset) { _, group in
                Section {
                    ForEach(group, id: \.self) { action in
                        ShortcutRow(action: action, recorder: recorder)
                    }
                }
            }

            Section {
                HStack {
                    Spacer()
                    Button("Restore Defaults") { recorder.restoreDefaults() }
                }
            }
        }
        .formStyle(.grouped)
    }
}

import KakelCore
import SwiftUI

/// Settings → Layout: the gap and the Almost Maximize size (PLAN Phase 6, D12).
struct LayoutPage: View {
    @Bindable var store: LayoutStore

    var body: some View {
        Form {
            Section {
                PageHeader(pane: .layout, description: "The space around snapped windows, and the size of Almost Maximize.")
            }

            Section {
                SettingRow(title: "Gap between windows",
                           subtitle: "A full gap at the screen edges, and one gap between two snapped windows.") {
                    Stepper(value: $store.gapSize, in: LayoutSettings.gapRange, step: 1) {
                        Text("\(Int(store.gapSize)) pt")
                            .monospacedDigit()
                    } onEditingChanged: { editing in
                        if !editing { store.logChange() }
                    }
                }

                SettingRow(title: "Almost Maximize size",
                           subtitle: "The window's share of the screen, centered.") {
                    HStack(spacing: 10) {
                        Slider(value: $store.almostMaximizeRatio, in: LayoutSettings.almostMaximizeRange, step: 0.05) { editing in
                            if !editing { store.logChange() }
                        }
                        .frame(width: 160)
                        Text("\(Int((store.almostMaximizeRatio * 100).rounded())) %")
                            .monospacedDigit()
                            .frame(width: 44, alignment: .trailing)
                    }
                }
            }
        }
        .formStyle(.grouped)
    }
}

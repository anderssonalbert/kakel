import KakelCore
import SwiftUI

/// One action: its name, its shortcut field and a clear button.
struct ShortcutRow: View {
    let action: WindowAction
    let recorder: ShortcutRecorder

    var body: some View {
        VStack(alignment: .trailing, spacing: 4) {
            SettingRow(title: action.title) {
                HStack(spacing: 6) {
                    ShortcutField(action: action, recorder: recorder)
                    Button { recorder.clear(action) } label: {
                        Image(systemName: "xmark.circle.fill")
                            .symbolRenderingMode(.hierarchical)
                            .foregroundStyle(.secondary)
                    }
                    .buttonStyle(.borderless)
                    .help("Remove the shortcut")
                    .opacity(current == nil ? 0 : 1)
                    .disabled(current == nil)
                }
            }
            if let error = recorder.error, error.action == action {
                Text(error.message)
                    .font(.callout)
                    .foregroundStyle(.red)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private var current: KeyCombo? {
        _ = recorder.revision
        return Shortcuts.current(action)
    }
}

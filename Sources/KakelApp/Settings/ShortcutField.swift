// Adapted from Clip (the author's app), Sources/ClipApp/Settings/ShortcutRecorder.swift (`ShortcutField`).

import KakelCore
import SwiftUI

/// The clickable shortcut field, as in most Mac apps.
struct ShortcutField: View {
    let action: WindowAction
    let recorder: ShortcutRecorder

    var body: some View {
        Button { recorder.toggle(action) } label: {
            Text(label)
                .foregroundStyle(isRecording || current == nil ? .secondary : .primary)
                .frame(minWidth: 120)
                .padding(.horizontal, 10)
                .frame(height: 26)
                .background(.quaternary.opacity(0.8), in: RoundedRectangle(cornerRadius: 6, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .strokeBorder(isRecording ? Color.accentColor : .clear, lineWidth: 2)
                }
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .focusEffectDisabled()
        .help(isRecording ? "Press the new shortcut. Escape cancels." : "Click to record a new shortcut")
    }

    private var isRecording: Bool { recorder.recording == action }

    private var current: KeyCombo? {
        _ = recorder.revision
        return Shortcuts.current(action)
    }

    private var label: String {
        if isRecording {
            return recorder.liveModifiers.isEmpty ? "Type shortcut…" : recorder.liveModifiers
        }
        return current.map(Shortcuts.text) ?? "Record Shortcut"
    }
}

// Ported from Clip (the author's app), Sources/ClipApp/Settings/SettingsComponents.swift.

import SwiftUI

/// A status row: green check or orange warning, a title, a detail line, and an optional button.
struct StatusRow<Trailing: View>: View {
    let title: String
    let detail: String
    let isOK: Bool
    @ViewBuilder let trailing: () -> Trailing

    var body: some View {
        HStack(alignment: .center, spacing: 10) {
            Image(systemName: isOK ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                .font(.system(size: 16))
                .foregroundStyle(isOK ? .green : .orange)
                .frame(width: 22)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                Text(detail)
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 12)
            trailing()
        }
    }
}

extension StatusRow where Trailing == EmptyView {
    init(title: String, detail: String, isOK: Bool) {
        self.init(title: title, detail: detail, isOK: isOK) { EmptyView() }
    }
}

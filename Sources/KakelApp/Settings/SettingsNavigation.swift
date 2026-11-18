import SwiftUI

/// Which page is open. Shared by the sidebar and the detail side.
@Observable
final class SettingsNavigation {
    var selection: SettingsPane = .general {
        didSet {
            if selection != oldValue { onSelect?(selection) }
        }
    }

    @ObservationIgnored var onSelect: ((SettingsPane) -> Void)?
}

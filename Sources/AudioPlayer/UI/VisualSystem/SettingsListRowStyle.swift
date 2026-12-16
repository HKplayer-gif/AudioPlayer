import SwiftUI

struct SettingsListRowStyle: ViewModifier {
    @Environment(\.visualStyleContext) private var visualStyle

    func body(content: Content) -> some View {
        content
            .padding(.horizontal, visualStyle.usesEnhancedAppearance ? 12 : 0)
            .padding(.vertical, visualStyle.usesEnhancedAppearance ? 9 : 0)
    }
}

extension View {
    func settingsListRow() -> some View { modifier(SettingsListRowStyle()) }
}

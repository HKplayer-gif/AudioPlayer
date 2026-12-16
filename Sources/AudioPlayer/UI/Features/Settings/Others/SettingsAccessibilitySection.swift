import SwiftUI

struct SettingsAccessibilitySection: View {
    @Environment(AppController.self) private var appController

    var body: some View {
        VStack(
            alignment: .leading,
            spacing: 10
        ) {
            GlowText("Permissions")
                .font(.headline)

            HStack {
                GlowText("Accessibility")
                Spacer()
                Button("Refresh") {
                    appController.refreshAccessibilityPermissionStatus()
                }
                .modifier(EnhancedToolbarButtonChrome())
                .fixedSize()

                Button("Open Settings") {
                    appController.keybindManager.openAccessibilitySettings()
                }
                .modifier(EnhancedToolbarButtonChrome())
                .fixedSize()

                VStack(alignment: .trailing, spacing: 2) {
                    GlowText(appController.keybindManager.accessibilityListenerStatus)
                        .foregroundStyle(
                            appController.keybindManager.isEventTapActive
                                ? .green
                                : .secondary
                        )
                    if let description = appController.keybindManager.accessibilityRequirementDescription {
                        GlowText(description)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                .multilineTextAlignment(.trailing)
                .id(appController.accessibilityPermissionRefreshToken)
            }
            .settingsListRow()
        }
        .frame(
            maxWidth: .infinity,
            alignment: .leading
        )
    }
}

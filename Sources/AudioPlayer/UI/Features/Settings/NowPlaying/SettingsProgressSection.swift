import SwiftUI

struct SettingsProgressSection: View {
    @Environment(\.visualStyleContext) private var visualStyle
    @Binding var draft: SettingsState

    var body: some View {
        VStack(
            alignment: .leading,
            spacing: visualStyle.usesEnhancedAppearance ? 0 : 10
        ) {
            GlowText("Progress Bar")
                .font(.headline)

            HStack {
                GlowText("Progress Save Mode")

                Spacer()

                SettingsOptionPicker(
                    selection: $draft.progressSaveMode,
                    options: [
                        SettingsPickerOption(value: .never, title: "Never"),
                        SettingsPickerOption(value: .everySecond, title: "Every Second"),
                        SettingsPickerOption(value: .everyFiveSeconds, title: "Every 5 Seconds"),
                        SettingsPickerOption(value: .everyTenSeconds, title: "Every 10 Seconds")
                    ]
                )
                .frame(width: 160)
            }
            .settingsListRow()
        }
        .frame(
            maxWidth: .infinity,
            alignment: .leading
        )
    }
}

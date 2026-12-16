import SwiftUI

struct SettingsAdjustmentAccuracySection: View {
    @Environment(\.visualStyleContext) private var visualStyle
    @Binding var draft: SettingsState

    var body: some View {
        VStack(
            alignment: .leading,
            spacing: visualStyle.usesEnhancedAppearance ? 0 : 10
        ) {
            GlowText("Adjustment Accuracy")
                .font(.headline)

            HStack {
                GlowText("Pitch")
                Spacer()
                SettingsOptionPicker(
                    selection: $draft.pitchAdjustmentAccuracy,
                    options: [
                        SettingsPickerOption(value: .semitone, title: "Semitones"),
                        SettingsPickerOption(value: .tenth, title: "0.1"),
                        SettingsPickerOption(value: .hundredth, title: "0.01")
                    ]
                )
                .frame(width: 160)
            }
            .settingsListRow()

            HStack {
                GlowText("Speed")
                Spacer()
                SettingsOptionPicker(
                    selection: $draft.speedAdjustmentStep,
                    options: [
                        SettingsPickerOption(value: 0.01, title: "1%"),
                        SettingsPickerOption(value: 0.05, title: "5%"),
                        SettingsPickerOption(value: 0.10, title: "10%")
                    ]
                )
                .frame(width: 160)
            }
            .settingsListRow()

            HStack {
                GlowText("Volume")
                Spacer()
                SettingsOptionPicker(
                    selection: $draft.volumeAdjustmentStep,
                    options: [
                        SettingsPickerOption(value: 0.01, title: "1%"),
                        SettingsPickerOption(value: 0.05, title: "5%"),
                        SettingsPickerOption(value: 0.10, title: "10%")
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

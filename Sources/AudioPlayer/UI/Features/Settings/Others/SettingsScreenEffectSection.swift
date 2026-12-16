import AppKit
import SwiftUI

struct SettingsScreenEffectSection: View {
    @Binding var draft: SettingsState
    @Environment(\.visualStyleContext) private var visualStyle

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            GlowText("Screen Effect")
                .font(.headline)

            HStack {
                GlowText("Show Quick Settings in Current Playing tab")
                Spacer()
                Toggle(
                    "",
                    isOn: $draft.showEffectToggleStateInCurrentPlayingTab
                )
                .labelsHidden()
                .frame(width: 160)
            }
            .settingsListRow()

            Divider()

            HStack {
                GlowText("Beat Rate Multiplier")
                Spacer()
                SettingsOptionPicker(
                    selection: $draft.screenEffectBeatRateMultiplier,
                    options: SettingsState.screenEffectBeatRateOptions.map { multiplier in
                        SettingsPickerOption(
                            value: multiplier,
                            title: String(format: multiplier == 0.125 ? "%.3f×" : "%.2f×", multiplier)
                        )
                    }
                )
                .frame(width: 180)
            }
            .settingsListRow()

            ScreenEffectNumericSettingRow(
                title: "Red Channel Multiplier",
                value: $draft.screenEffectRedMultiplier,
                range: 0.0...1.0,
                precision: 2,
                suffix: "×",
                step: 0.25,
                fineStep: 0.01,
                visualUnit: 0.25
            )

            ScreenEffectNumericSettingRow(
                title: "Green Channel Multiplier",
                value: $draft.screenEffectGreenMultiplier,
                range: 0.0...1.0,
                precision: 2,
                suffix: "×",
                step: 0.25,
                fineStep: 0.01,
                visualUnit: 0.25
            )

            ScreenEffectNumericSettingRow(
                title: "Blue Channel Multiplier",
                value: $draft.screenEffectBlueMultiplier,
                range: 0.0...1.0,
                precision: 2,
                suffix: "×",
                step: 0.25,
                fineStep: 0.01,
                visualUnit: 0.25
            )

            ScreenEffectNumericSettingRow(
                title: "Pulse Strength",
                value: $draft.screenEffectStrength,
                range: 0.75...2.0,
                precision: 2,
                suffix: "×",
                step: 0.25,
                fineStep: 0.01,
                visualUnit: 0.25
            )

            ScreenEffectNumericSettingRow(
                title: "Hold Duration",
                value: $draft.screenEffectHoldDuration,
                range: 0...10,
                precision: 2,
                suffix: " s",
                step: 0.01,
                fineStep: 0.25,
                visualUnit: 1.0
            )

            ScreenEffectNumericSettingRow(
                title: "Fade In Duration",
                value: $draft.screenEffectFadeInDuration,
                range: 0...5,
                precision: 2,
                suffix: " s",
                step: 0.01,
                fineStep: 0.25,
                visualUnit: 1.0
            )

            ScreenEffectNumericSettingRow(
                title: "Fade Out Duration",
                value: $draft.screenEffectFadeOutDuration,
                range: 0...5,
                precision: 2,
                suffix: " s",
                step: 0.01,
                fineStep: 0.25,
                visualUnit: 1.0
            )

            HStack(alignment: .center) {
                GlowText("Trigger Key")
                Spacer()
                SettingsHotKeyCaptureField(
                    keyLabel: (draft.screenEffectTriggerShift ? "⇧ + " : "")
                        + draft.screenEffectTriggerKeyLabel,
                    isEnhanced: visualStyle.usesEnhancedAppearance,
                    glowColorHex: visualStyle.theme.glowColorHex,
                    onCapture: { code, label, shift in
                        guard !(code == draft.animationTriggerKeyCode
                            && shift == draft.animationTriggerShift) else {
                            NSSound.beep()
                            return
                        }
                        draft.screenEffectTriggerKeyCode = code
                        draft.screenEffectTriggerKeyLabel = label
                        draft.screenEffectTriggerShift = shift
                    },
                    onCancel: {}
                )
                .frame(width: 220, height: 32)
            }

        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }


}

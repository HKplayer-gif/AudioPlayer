import SwiftUI

struct ScreenEffectNumericSettingRow: View {
    @Environment(\.visualStyleContext) private var visualStyle

    let title: String
    @Binding var value: Double
    let range: ClosedRange<Double>
    let precision: Int
    let suffix: String
    var step: Double = 0.0025
    var fineStep: Double? = nil
    var visualUnit: Double? = nil

    var body: some View {
        numericSettingRow(
            title: title,
            value: $value,
            range: range,
            precision: precision,
            suffix: suffix,
            step: step,
            fineStep: fineStep,
            visualUnit: visualUnit
        )
    }

    private func numericSettingRow(
        title: String,
        value: Binding<Double>,
        range: ClosedRange<Double>,
        precision: Int,
        suffix: String,
        step: Double = 0.0025,
        fineStep: Double? = nil,
        visualUnit: Double? = nil
    ) -> some View {
        return HStack {
            GlowText(title)
            Spacer()
            NumericSettingTextField(
                value: value,
                range: range,
                precision: precision,
                suffix: suffix
            )
            WakeSlider(
                value: value,
                in: range,
                step: step,
                fineStep: fineStep,
                visualUnit: visualUnit ?? ((range.upperBound - range.lowerBound) / 48),
                showsStepMarkers: false,
                accessibilityLabel: title
            )
            .overlay {
                if !visualStyle.usesEnhancedAppearance {
                    ShiftSliderFineAdjustment(value: value, range: range, step: fineStep ?? step)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .allowsHitTesting(false)
                }
            }
            .frame(width: 180)
        }
            .settingsListRow()
    }


}

private struct NumericSettingTextField: View {
    @Environment(\.visualStyleContext) private var visualStyle
    @Binding var value: Double
    let range: ClosedRange<Double>
    let precision: Int
    let suffix: String

    @State private var text = ""
    @FocusState private var isFocused: Bool

    var body: some View {
        HStack(spacing: 4) {
            Group {
                if visualStyle.usesEnhancedAppearance {
                    numericTextField
                        .textFieldStyle(.plain)
                        .foregroundStyle(Color.white)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 4)
                        .background(Color.black.opacity(0.98))
                        .overlay {
                            RoundedRectangle(cornerRadius: 5)
                                .strokeBorder(Color.white.opacity(0.78), lineWidth: 0.8)
                        }
                        .shadow(
                            color: Color(rgbHex: visualStyle.theme.glowColorHex).opacity(0.22),
                            radius: 3
                        )
                } else {
                    numericTextField
                        .textFieldStyle(.roundedBorder)
                }
            }
            .frame(width: 68)

            GlowText(suffix)
                .foregroundStyle(.secondary)
                .monospacedDigit()
        }
    }


    private var numericTextField: some View {
        TextField("", text: $text)
            .multilineTextAlignment(.trailing)
            .monospacedDigit()
            .focused($isFocused)
            .onAppear(perform: synchronizeText)
            .onSubmit(commit)
            .onChange(of: text) { _, newText in
                applyValidText(newText)
            }
            .onChange(of: isFocused) { _, focused in
                if !focused { commit() }
            }
            .onChange(of: value) { _, _ in
                if !isFocused { synchronizeText() }
            }
    }

    private func synchronizeText() {
        text = String(format: "%.*f", precision, value)
    }

    private func applyValidText(_ rawText: String) {
        let candidate = rawText.trimmingCharacters(in: .whitespacesAndNewlines)
        let decimalPattern = #"^[+-]?(?:[0-9]+(?:\.[0-9]*)?|\.[0-9]+)$"#
        guard candidate.range(of: decimalPattern, options: .regularExpression) != nil,
              let parsed = Double(candidate),
              parsed.isFinite,
              range.contains(parsed) else { return }
        let scale = pow(10.0, Double(precision))
        value = (parsed * scale).rounded() / scale
    }

    private func commit() {
        applyValidText(text)
        synchronizeText()
    }
}
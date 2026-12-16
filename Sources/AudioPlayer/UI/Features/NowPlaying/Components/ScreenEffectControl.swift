import SwiftUI

struct ScreenEffectControl: View {
    @Environment(AppController.self) private var appController
    @Environment(\.visualStyleContext) private var visualStyle

    private var isAvailable: Bool {
        appController.settings.bpmKeyEnabled
    }

    private var isEnabled: Bool {
        appController.screenEffectController.status == .enabled
    }

    var body: some View {
        Button {
            appController.toggleScreenEffectFromHotKey()
        } label: {
            HStack(spacing: 5) {
                ScreenEffectSymbol()
                Text(isAvailable ? (isEnabled ? "On" : "Off") : "N/A")
                    .font(.caption.weight(.medium))
                    .lineLimit(1)
            }
            .foregroundStyle(
                !isAvailable
                    ? Color.secondary
                    : (isEnabled ? Color.green : (visualStyle.usesEnhancedAppearance ? Color.white : Color.primary))
            )
        }
        .modifier(EnhancedToolbarButtonChrome(nativeBordered: true))
        .disabled(!isAvailable)
        .accessibilityLabel(
            isAvailable
                ? "Screen Effect \(isEnabled ? "Enabled" : "Disabled")"
                : "Screen Effect Unavailable"
        )
        .help(
            isAvailable
                ? "Screen Effect: \(isEnabled ? "Enabled" : "Disabled")"
                : "Enable BPM & Key to use Screen Effect"
        )
    }
}


struct ScreenEffectBeatRateControl: View {
    @Environment(\.visualStyleContext) private var visualStyle
    @Environment(AppController.self) private var appController
    @State private var isPresented = false

    private var multiplier: Double {
        appController.settings.screenEffectBeatRateMultiplier
    }

    var body: some View {
        Button {
            isPresented.toggle()
        } label: {
            HStack(spacing: 5) {
                ScreenEffectSymbol()
                Text(String(format: multiplier == 0.125 ? "%.3f×" : "%.2f×", multiplier))
                    .font(.body)
                    .monospacedDigit()
                    .lineLimit(1)
            }
            .frame(minHeight: 18, alignment: .center)
        }
        .modifier(EnhancedToolbarButtonChrome(nativeBordered: true))
        .popover(isPresented: $isPresented, arrowEdge: .bottom) {
            VStack(spacing: 4) {
                ForEach(SettingsState.screenEffectBeatRateOptions, id: \.self) { option in
                    ScreenEffectBeatRateOptionRow(
                        multiplier: option,
                        isSelected: option == multiplier,
                        onSelect: {
                            var updatedSettings = appController.settings
                            updatedSettings.screenEffectBeatRateMultiplier = option
                            appController.saveSettings(updatedSettings)
                            isPresented = false
                        }
                    )
                }
            }
            .padding(8)
            .frame(width: 180)
            .background(
                visualStyle.usesEnhancedAppearance
                    ? EnhancedPalette.panel(themeHex: visualStyle.theme.themeColorHex)
                    : Color(nsColor: .controlBackgroundColor),
                in: RoundedRectangle(cornerRadius: 10)
            )
        }
        .accessibilityLabel("Screen Effect Beat Rate Multiplier")
        .help("Screen Effect Beat Rate: \(String(format: multiplier == 0.125 ? "%.3f×" : "%.2f×", multiplier)). Click to change.")
    }
}

private struct ScreenEffectBeatRateOptionRow: View {
    @Environment(\.visualStyleContext) private var visualStyle
    @State private var isHovered = false

    let multiplier: Double
    let isSelected: Bool
    let onSelect: () -> Void

    private var background: Color {
        if visualStyle.usesEnhancedAppearance {
            if isSelected { return EnhancedPalette.hover(themeHex: visualStyle.theme.themeColorHex) }
            if isHovered { return EnhancedPalette.raised(themeHex: visualStyle.theme.themeColorHex) }
            return .clear
        }
        return Color.secondary.opacity(isSelected ? 0.50 : (isHovered ? 0.25 : 0))
    }

    var body: some View {
        Button(action: onSelect) {
            HStack {
                GlowText(String(format: multiplier == 0.125 ? "%.3f×" : "%.2f×", multiplier))
                Spacer()
                if isSelected { Image(systemName: "checkmark") }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 7)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 6).fill(background))
            .contentShape(RoundedRectangle(cornerRadius: 6))
        }
        .buttonStyle(.plain)
        .onHover { isHovered = $0 }
        .onChange(of: visualStyle.usesEnhancedAppearance) { _, _ in isHovered = false }
    }
}


private struct ScreenEffectSymbol: View {
    var body: some View {
        Image(systemName: "waveform.path.ecg")
            .font(.system(size: 14, weight: .regular))
            .frame(width: 16, height: 16, alignment: .center)
            .accessibilityHidden(true)
    }
}

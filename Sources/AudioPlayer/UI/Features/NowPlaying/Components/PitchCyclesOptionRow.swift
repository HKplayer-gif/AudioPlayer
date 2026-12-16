import SwiftUI

struct PitchCyclesOptionRow: View {

    @Environment(\.visualStyleContext) private var visualStyle
    let title: String
    let enabled: Bool
    let isEnabled: Bool
    let onSelect: (Bool) -> Void

    @State private var isHovered = false

    private var optionBackground: Color {
        if visualStyle.usesEnhancedAppearance {
            if isEnabled == enabled {
                return EnhancedPalette.hover(themeHex: visualStyle.theme.themeColorHex)
            }
            if isHovered {
                return EnhancedPalette.raised(themeHex: visualStyle.theme.themeColorHex)
            }
            return .clear
        }
        return Color.secondary.opacity(backgroundOpacity)
    }

    private var backgroundOpacity: Double {
        if isEnabled == enabled {
            return 0.50
        }

        if isHovered {
            return 0.25
        }

        return 0.0
    }

    var body: some View {

        Button {
            onSelect(enabled)
        } label: {
            HStack {
                GlowText(title)
                Spacer()
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 7)
            .frame(
                maxWidth: .infinity,
                alignment: .leading
            )
            .background {
                RoundedRectangle(cornerRadius: 6)
                    .fill(optionBackground)
            }
            .contentShape(
                RoundedRectangle(cornerRadius: 6)
            )
        }
        .buttonStyle(.plain)
        .onHover { hovering in
            isHovered = hovering
        }
        .onChange(of: visualStyle.usesEnhancedAppearance) { _, _ in
            isHovered = false
        }
    }
}

import SwiftUI

/// Gives system-backed settings pickers a consistent dark, outlined surface
/// in Animation mode while leaving Native controls untouched.
struct EnhancedSettingsPickerChrome: ViewModifier {
    @Environment(\.visualStyleContext) private var visualStyle

    func body(content: Content) -> some View {
        if visualStyle.usesEnhancedAppearance {
            content
                .foregroundStyle(Color.white)
                .tint(.white)
                .padding(.horizontal, 7)
                .padding(.vertical, 3)
                .background {
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .fill(Color.black.opacity(0.96))
                }
                .overlay {
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .strokeBorder(Color.white.opacity(0.78), lineWidth: 0.8)
                }
                .shadow(
                    color: Color(rgbHex: visualStyle.theme.glowColorHex).opacity(0.22),
                    radius: 3
                )
        } else {
            content
        }
    }
}

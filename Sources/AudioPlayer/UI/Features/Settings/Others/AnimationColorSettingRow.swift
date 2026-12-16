import SwiftUI

struct AnimationColorSettingRow: View {
    @Environment(\.visualStyleContext) private var visualStyle

    let title: String
    @Binding var color: Color
    let resetHex: UInt32

    var body: some View {
        HStack {
            GlowText(title)
            Spacer()
            Button("Reset") {
                color = Color(rgbHex: resetHex)
            }
            .modifier(EnhancedCapsuleButtonChrome())

            ColorPicker("", selection: $color, supportsOpacity: false)
                .labelsHidden()
                .frame(width: 150)
                .padding(visualStyle.usesEnhancedAppearance ? 4 : 0)
                .background {
                    if visualStyle.usesEnhancedAppearance {
                        RoundedRectangle(cornerRadius: 6).fill(Color.black)
                    }
                }
                .overlay {
                    if visualStyle.usesEnhancedAppearance {
                        RoundedRectangle(cornerRadius: 6)
                            .strokeBorder(Color.white.opacity(0.92), lineWidth: 0.85)
                            .allowsHitTesting(false)
                    }
                }
        }
    }
}

import SwiftUI

struct EnhancedToolbarButtonChrome: ViewModifier {
    @Environment(\.visualStyleContext) private var visualStyle
    @State private var isHovered = false
    var nativeBordered = false
    var glowIntensity: Double = 1.0

    @ViewBuilder
    func body(content: Content) -> some View {
        Group {
            if visualStyle.usesEnhancedAppearance {
                content
                    .buttonStyle(EnhancedToolbarButtonStyle(
                        isHovered: isHovered,
                        glowIntensity: glowIntensity
                    ))
                    .onHover { hovering in
                        withAnimation(.easeOut(duration: 0.12)) { isHovered = hovering }
                    }
            } else if nativeBordered {
                content.buttonStyle(.bordered)
            } else {
                content
            }
        }
        .onChange(of: visualStyle.usesEnhancedAppearance) { _, _ in
            isHovered = false
        }
    }
}

private struct EnhancedToolbarButtonStyle: ButtonStyle {
    let isHovered: Bool
    let glowIntensity: Double

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .padding(.horizontal, 8)
            .padding(.vertical, 5)
            .foregroundStyle(Color.white)
            .modifier(EnhancedTextGlow(intensity: glowIntensity))
            .frame(minHeight: 28)
            .contentShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
            .background {
                RoundedRectangle(cornerRadius: 6, style: .continuous)
                    .fill(isHovered ? Color(rgbHex: 0x323264) : Color(rgbHex: 0x000010))
            }
            .overlay {
                RoundedRectangle(cornerRadius: 6, style: .continuous)
                    .strokeBorder(Color.white.opacity(0.88), lineWidth: 0.8)
            }
            .shadow(
                color: isHovered ? Color(rgbHex: 0x323264).opacity(0.45 * glowIntensity) : .clear,
                radius: 5 * glowIntensity
            )
            .opacity(configuration.isPressed ? 0.82 : 1)
    }
}

struct EnhancedCapsuleButtonChrome: ViewModifier {
    @Environment(\.visualStyleContext) private var visualStyle
    @State private var isHovered = false

    @ViewBuilder
    func body(content: Content) -> some View {
        Group {
            if visualStyle.usesEnhancedAppearance {
                content
                    .buttonStyle(EnhancedCapsuleButtonStyle(isHovered: isHovered))
                    .onHover { hovering in
                        withAnimation(.easeOut(duration: 0.12)) { isHovered = hovering }
                    }
            } else {
                content
            }
        }
        .onChange(of: visualStyle.usesEnhancedAppearance) { _, _ in
            isHovered = false
        }
    }
}

private struct EnhancedCapsuleButtonStyle: ButtonStyle {
    let isHovered: Bool

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .padding(.horizontal, 11)
            .padding(.vertical, 5)
            .foregroundStyle(Color.white)
            .modifier(EnhancedTextGlow())
            .contentShape(Capsule())
            .background {
                Capsule().fill(isHovered ? Color(rgbHex: 0x202020) : Color.black)
            }
            .overlay {
                Capsule().strokeBorder(Color.white.opacity(0.9), lineWidth: 0.85)
            }
            .opacity(configuration.isPressed ? 0.82 : 1)
    }
}

struct EnhancedDestructiveButtonChrome: ViewModifier {
    @Environment(\.visualStyleContext) private var visualStyle

    @ViewBuilder
    func body(content: Content) -> some View {
        if visualStyle.usesEnhancedAppearance {
            content.buttonStyle(EnhancedDestructiveButtonStyle())
        } else {
            content.buttonStyle(.borderedProminent).tint(.red)
        }
    }
}

private struct EnhancedDestructiveButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .padding(.horizontal, 10)
            .padding(.vertical, 7)
            .foregroundStyle(Color.white)
            .modifier(EnhancedTextGlow())
            .contentShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
            .background {
                RoundedRectangle(cornerRadius: 6, style: .continuous)
                    .fill(Color.red.opacity(configuration.isPressed ? 0.68 : 0.88))
            }
            .overlay {
                RoundedRectangle(cornerRadius: 6, style: .continuous)
                    .strokeBorder(Color.white.opacity(0.88), lineWidth: 0.8)
            }
            .shadow(color: .red.opacity(configuration.isPressed ? 0.2 : 0.48), radius: 7)
            .frame(minHeight: 30)
    }
}

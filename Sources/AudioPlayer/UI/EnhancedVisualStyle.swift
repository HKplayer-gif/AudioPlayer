import SwiftUI
import AppKit

enum EnhancedPalette {
    static let edgeGlow = Color(red: 192.0 / 255.0, green: 192.0 / 255.0, blue: 192.0 / 255.0)

    static func background(themeHex: UInt32) -> Color { scaled(themeHex, by: 0.12) }
    static func sidebar(themeHex: UInt32) -> Color { scaled(themeHex, by: 0.78) }
    static func panel(themeHex: UInt32) -> Color { scaled(themeHex, by: 0.42) }
    static func raised(themeHex: UInt32) -> Color { scaled(themeHex, by: 0.64) }
    static func hover(themeHex: UInt32) -> Color { scaled(themeHex, by: 0.92) }

    private static func scaled(_ hex: UInt32, by factor: Double) -> Color {
        let red = Double((hex >> 16) & 0xFF) / 255.0 * factor
        let green = Double((hex >> 8) & 0xFF) / 255.0 * factor
        let blue = Double(hex & 0xFF) / 255.0 * factor
        return Color(red: min(red, 1), green: min(green, 1), blue: min(blue, 1))
    }
}

extension Color {
    init(rgbHex: UInt32) {
        self.init(
            .sRGB,
            red: Double((rgbHex >> 16) & 0xFF) / 255.0,
            green: Double((rgbHex >> 8) & 0xFF) / 255.0,
            blue: Double(rgbHex & 0xFF) / 255.0,
            opacity: 1
        )
    }

    var rgbHex: UInt32 {
        let resolved = NSColor(self).usingColorSpace(.deviceRGB) ?? .white
        let red = UInt32((resolved.redComponent * 255).rounded())
        let green = UInt32((resolved.greenComponent * 255).rounded())
        let blue = UInt32((resolved.blueComponent * 255).rounded())
        return (red << 16) | (green << 8) | blue
    }
}

struct GlowText: View {
    @Environment(AppController.self) private var appController
    private let content: Text

    init(_ key: LocalizedStringKey) { content = Text(key) }
    init(_ value: String) { content = Text(value) }
    init(verbatim value: String) { content = Text(verbatim: value) }
    init(_ value: AttributedString) { content = Text(value) }

    var body: some View {
        content.modifier(EnhancedTextGlow())
    }

}

struct EnhancedTextGlow: ViewModifier {
    @Environment(AppController.self) private var appController

    func body(content: Content) -> some View {
        let glow = Color(rgbHex: appController.settings.animationGlowColorHex)
        content
            .shadow(color: appController.isEnhancedAnimationEnabled ? glow.opacity(0.52) : .clear, radius: 3.5, x: 0, y: 0)
            .shadow(color: appController.isEnhancedAnimationEnabled ? glow.opacity(0.30) : .clear, radius: 7, x: 0, y: 0)
            .shadow(color: appController.isEnhancedAnimationEnabled ? glow.opacity(0.16) : .clear, radius: 13, x: 0, y: 0)
    }
}

struct SettingsListRowStyle: ViewModifier {
    @Environment(AppController.self) private var appController
    @State private var isHovered = false

    func body(content: Content) -> some View {
        content
            .padding(.horizontal, 12)
            .padding(.vertical, 9)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background {
                if appController.isEnhancedAnimationEnabled && isHovered {
                    Rectangle()
                        .fill(EnhancedPalette.hover(themeHex: appController.settings.animationThemeColorHex).opacity(0.82))
                }
            }
            .overlay(alignment: .bottom) {
                Rectangle()
                    .fill(Color.secondary.opacity(appController.isEnhancedAnimationEnabled ? 0.22 : 0.18))
                    .frame(height: 0.5)
                    .allowsHitTesting(false)
            }
            .overlay {
                if appController.isEnhancedAnimationEnabled && isHovered {
                    RoundedRectangle(cornerRadius: 3, style: .continuous)
                        .strokeBorder(EnhancedPalette.edgeGlow.opacity(0.78), lineWidth: 0.75)
                        .shadow(color: EnhancedPalette.edgeGlow.opacity(0.30), radius: 3)
                        .allowsHitTesting(false)
                }
            }
            .contentShape(Rectangle())
            .onHover { hovering in
                guard appController.isEnhancedAnimationEnabled else {
                    isHovered = false
                    return
                }
                withAnimation(.easeOut(duration: 0.14)) { isHovered = hovering }
            }
    }
}

extension View {
    func settingsListRow() -> some View { modifier(SettingsListRowStyle()) }
}

struct EnhancedCheckboxToggleStyle: ToggleStyle {
    @Environment(AppController.self) private var appController

    func makeBody(configuration: Configuration) -> some View {
        if appController.isEnhancedAnimationEnabled {
            Button {
                withAnimation(.easeInOut(duration: 0.18)) {
                    configuration.isOn.toggle()
                }
            } label: {
                HStack(spacing: 8) {
                    configuration.label
                    RoundedRectangle(cornerRadius: 4, style: .continuous)
                        .fill(configuration.isOn ? Color.white : Color(rgbHex: 0x777777))
                        .overlay {
                            RoundedRectangle(cornerRadius: 4, style: .continuous)
                                .strokeBorder(
                                    configuration.isOn ? Color.white : Color(rgbHex: 0x777777),
                                    lineWidth: 1.15
                                )
                        }
                        .overlay {
                            RoundedRectangle(cornerRadius: 3.2, style: .continuous)
                                .fill(Color.black)
                                .padding(1.8)
                        }
                        .frame(width: 18, height: 18)
                        .shadow(color: .white.opacity(0.12), radius: 2)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isButton)
            .accessibilityValue(configuration.isOn ? "On" : "Off")
        } else {
            SwitchToggleStyle().makeBody(configuration: configuration)
        }
    }
}

struct EnhancedToolbarButtonChrome: ViewModifier {
    @Environment(AppController.self) private var appController
    @State private var isHovered = false
    var nativeBordered = false

    @ViewBuilder
    func body(content: Content) -> some View {
        if appController.isEnhancedAnimationEnabled {
            content
                .buttonStyle(EnhancedToolbarButtonStyle(isHovered: isHovered))
                .onHover { hovering in
                    withAnimation(.easeOut(duration: 0.12)) { isHovered = hovering }
                }
        } else if nativeBordered {
            content.buttonStyle(.bordered)
        } else {
            content
        }
    }
}

private struct EnhancedToolbarButtonStyle: ButtonStyle {
    let isHovered: Bool

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .padding(.horizontal, 8)
            .padding(.vertical, 5)
            .foregroundStyle(Color.white)
            .modifier(EnhancedTextGlow())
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
            .shadow(color: isHovered ? Color(rgbHex: 0x323264).opacity(0.45) : .clear, radius: 5)
            .opacity(configuration.isPressed ? 0.82 : 1)
    }
}

struct EnhancedCapsuleButtonChrome: ViewModifier {
    @Environment(AppController.self) private var appController
    @State private var isHovered = false

    @ViewBuilder
    func body(content: Content) -> some View {
        if appController.isEnhancedAnimationEnabled {
            content
                .buttonStyle(EnhancedCapsuleButtonStyle(isHovered: isHovered))
                .onHover { hovering in
                    withAnimation(.easeOut(duration: 0.12)) { isHovered = hovering }
                }
        } else {
            content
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
    @Environment(AppController.self) private var appController

    @ViewBuilder
    func body(content: Content) -> some View {
        if appController.isEnhancedAnimationEnabled {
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


struct EnhancedDetailSurface: View {
    let themeHex: UInt32

    var body: some View {
        ZStack {
            EnhancedPalette.sidebar(themeHex: themeHex)
            LinearGradient(
                colors: [
                    Color(rgbHex: themeHex).opacity(0.20),
                    Color(rgbHex: themeHex).opacity(0.055),
                    Color.black.opacity(0.24)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
    }
}

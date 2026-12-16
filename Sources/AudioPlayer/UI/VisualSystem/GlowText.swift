import SwiftUI

struct GlowText: View {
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
    @Environment(\.visualStyleContext) private var visualStyle
    var intensity: Double = 1.0

    func body(content: Content) -> some View {
        let glow = Color(rgbHex: visualStyle.theme.glowColorHex)
        let isEnhanced = visualStyle.usesEnhancedAppearance

        content
            .shadow(color: isEnhanced ? glow.opacity(0.52 * intensity) : .clear, radius: 3.5 * intensity, x: 0, y: 0)
            .shadow(color: isEnhanced ? glow.opacity(0.30 * intensity) : .clear, radius: 7 * intensity, x: 0, y: 0)
            .shadow(color: isEnhanced ? glow.opacity(0.16 * intensity) : .clear, radius: 13 * intensity, x: 0, y: 0)
    }
}

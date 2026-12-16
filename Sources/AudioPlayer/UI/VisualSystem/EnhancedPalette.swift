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

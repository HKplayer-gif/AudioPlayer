import SwiftUI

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

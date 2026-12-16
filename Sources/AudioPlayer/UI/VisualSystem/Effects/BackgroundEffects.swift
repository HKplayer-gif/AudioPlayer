import SwiftUI
import AppKit

struct RightDarkenGradientView: View {
    var body: some View {
        GeometryReader { geometry in
            LinearGradient(stops: [
                .init(color: .clear, location: 0),
                .init(color: .clear, location: 0.33),
                .init(color: .black.opacity(0.35), location: 1)
            ], startPoint: .leading, endPoint: .trailing)
            .frame(width: geometry.size.width, height: geometry.size.height)
            .blendMode(.multiply)
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

struct SpectrumBackgroundView: View {
    let displayModel: SpectrumDisplayModel
    let themeHex: UInt32
    let secondaryHex: UInt32
    let isRenderingAllowed: Bool

    @State private var spectrumOpacity = 0.0

    private var boostedTheme: Color {
        let source = Color(rgbHex: themeHex)
        let ns = NSColor(source).usingColorSpace(.deviceRGB) ?? .white
        return Color(red: min(1, ns.redComponent * 1.38),
                     green: min(1, ns.greenComponent * 1.38),
                     blue: min(1, ns.blueComponent * 1.38))
    }

    var body: some View {
        TimelineView(
            .animation(
                minimumInterval: 1.0 / 30.0,
                paused: !isRenderingAllowed
                    || !displayModel.levels.contains(where: { $0 > 0.001 })
            )
        ) { timeline in
            let levels = displayModel.interpolatedLevels(at: timeline.date)
            Canvas { context, size in

                guard !levels.isEmpty, size.width > 0, size.height > 0 else { return }
                let count = levels.count
                let gap: CGFloat = 4
                let barWidth = max(1, (size.width - CGFloat(count - 1) * gap) / CGFloat(count))
                let base = boostedTheme
                let secondary = Color(rgbHex: secondaryHex)
                var barsPath = Path()

                for index in 0..<count {
                    let level = min(max(CGFloat(levels[index]), 0), 1)
                    // A gentler response curve keeps quiet passages visibly alive
                    // while preserving larger excursions for stronger transients.
                    let eased = pow(level, 0.76)
                    let height = max(4.5, size.height * 0.58 * eased)
                    let rect = CGRect(
                        x: CGFloat(index) * (barWidth + gap),
                        y: size.height - height,
                        width: barWidth,
                        height: height
                    )
                    barsPath.addPath(Path(roundedRect: rect, cornerRadius: min(2, barWidth * 0.25)))
                }

                // Batch all bars into one path. The previous implementation created
                // 48 independent gradient fills and 48 blend layers on every refresh.
                context.fill(
                    barsPath,
                    with: .linearGradient(
                        Gradient(colors: [
                            .white.opacity(0.22), base.opacity(0.42), base.opacity(0.18),
                        ]),
                        startPoint: CGPoint(x: 0, y: 0),
                        endPoint: CGPoint(x: 0, y: size.height)
                    )
                )
                context.drawLayer { layer in
                    layer.blendMode = .screen
                    layer.fill(
                        barsPath,
                        with: .linearGradient(
                            Gradient(colors: [secondary.opacity(0.12), secondary.opacity(0.36)]),
                            startPoint: CGPoint(x: 0, y: 0),
                            endPoint: CGPoint(x: 0, y: size.height)
                        )
                    )
                }

            }
        }
        .overlay {
            LinearGradient(stops: [
                .init(color: Color(rgbHex: 0x323232), location: 0.50),
                .init(color: Color(rgbHex: 0x323232).opacity(0.55), location: 0.72),
                .init(color: Color(rgbHex: 0x323232).opacity(0), location: 1)
            ], startPoint: .bottom, endPoint: .top)
            .allowsHitTesting(false)
        }
        .mask {
            LinearGradient(stops: [
                .init(color: .clear, location: 0),
                .init(color: .white.opacity(0.72), location: 0.22),
                .init(color: .white, location: 0.78),
                .init(color: .white.opacity(0.35), location: 1)
            ], startPoint: .top, endPoint: .bottom)
        }
        .opacity(spectrumOpacity * 0.72)
        .onAppear {
            withAnimation(.easeOut(duration: 0.75)) {
                spectrumOpacity = 1
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

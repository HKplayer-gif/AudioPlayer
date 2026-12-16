import SwiftUI

/// A restrained, hover-triggered native SwiftUI adaptation of React Bits Shiny Text.
/// The sheen runs once per hover instead of continuously animating every visible row.
struct ShinyTextLabel: View {
    @Environment(\.visualStyleContext) private var visualStyle
    @Environment(\.colorScheme) private var colorScheme

    let text: String
    let isHovered: Bool

    @State private var sweepProgress: CGFloat = -0.55

    private var shouldSweep: Bool {
        isHovered && visualStyle.usesEnhancedAppearance && visualStyle.motion.allowsDecorativeMotion
    }

    private var sheenColor: Color {
        colorScheme == .dark ? .white : .black
    }

    var body: some View {
        GlowText(text)
            .lineLimit(1)
            .overlay {
                GeometryReader { geometry in
                    if visualStyle.usesEnhancedAppearance {
                        LinearGradient(
                            colors: [
                                sheenColor.opacity(0),
                                sheenColor.opacity(0.34),
                                sheenColor.opacity(0)
                            ],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                        .frame(width: max(18, geometry.size.width * 0.42))
                        .rotationEffect(.degrees(20))
                        .offset(x: geometry.size.width * sweepProgress)
                        .mask {
                            GlowText(text)
                                .lineLimit(1)
                                .frame(
                                    width: geometry.size.width,
                                    height: geometry.size.height,
                                    alignment: .leading
                                )
                        }
                        .clipped()
                        .allowsHitTesting(false)
                    }
                }
            }
            .onChange(of: shouldSweep) { _, active in
                guard active else {
                    var transaction = Transaction()
                    transaction.disablesAnimations = true
                    withTransaction(transaction) {
                        sweepProgress = -0.55
                    }
                    return
                }

                sweepProgress = -0.55
                withAnimation(.easeInOut(duration: 1.15)) {
                    sweepProgress = 1.15
                }
            }
    }
}

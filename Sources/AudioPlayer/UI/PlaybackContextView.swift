import SwiftUI

struct PlaybackContextView: View {

    @Environment(AppController.self) private var appController
    @Environment(\.visualStyleContext) private var visualStyle

    private let rowHeight: CGFloat = 34

    private var visibleRows: Int {
        9
    }

    @State private var visualCenter: Double?
    @State private var queueIdentity: ObjectIdentifier?

    private var queue: PlaybackQueue? {
        appController.playbackQueue
    }

    private var currentIndex: Int? {
        appController.playbackQueueCurrentIndex
    }

    var body: some View {
        Group {
            if let queue, let currentIndex {
                PlaybackContextWindow(
                    queue: queue,
                    currentIndex: currentIndex,
                    visualCenter: visualCenter ?? Double(currentIndex),
                    rowHeight: rowHeight,
                    visibleRows: visibleRows,
                    onDoubleClick: { index in
                        appController.playPlaybackQueueIndex(index)
                    }
                )
            } else {
                GlowText("No Playback Queue")
                    .font(.body)
                    .foregroundStyle(.secondary)
                    .frame(height: rowHeight * CGFloat(visibleRows))
                    .frame(maxWidth: .infinity)
                    .background(contextBackground)
                    .clipShape(RoundedRectangle(cornerRadius: 10))
            }
        }
        .frame(width: 220)
        .modifier(SpotlightBorderBeam(
            cornerRadius: 10,
            tint: Color(rgbHex: visualStyle.theme.glowColorHex),
            isEnabled: visualStyle.usesEnhancedAppearance
        ))
        .onAppear {
            resetPosition()
        }
        .onChange(of: currentQueueIdentity) { _, _ in
            resetPosition()
        }
        .onChange(of: currentIndex) { _, newIndex in
            guard let newIndex else {
                return
            }

            guard queueIdentity == currentQueueIdentity else {
                resetPosition()
                return
            }

            withAnimation(.easeInOut(duration: 0.38)) {
                visualCenter = Double(newIndex)
            }
        }
    }

    private var currentQueueIdentity: ObjectIdentifier? {
        guard let queue else {
            return nil
        }

        return ObjectIdentifier(queue)
    }

    private var contextSurfaceColor: Color {
        visualStyle.usesEnhancedAppearance
            ? EnhancedPalette.panel(themeHex: visualStyle.theme.themeColorHex)
            : Color(nsColor: .controlBackgroundColor)
    }

    private var contextBackground: some View {
        RoundedRectangle(cornerRadius: 10)
            .fill(contextSurfaceColor)
            .overlay {
                if !visualStyle.usesEnhancedAppearance {
                    RoundedRectangle(cornerRadius: 10)
                        .stroke(Color.primary.opacity(0.12), lineWidth: 1)
                }
            }
    }

    private func resetPosition() {
        visualCenter = currentIndex.map(Double.init)
        queueIdentity = currentQueueIdentity
    }
}

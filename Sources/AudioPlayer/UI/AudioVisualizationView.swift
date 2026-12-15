import SwiftUI

struct AudioVisualizationView: View {
    let analysis: WaveformAnalysis?
    let progress: TimeInterval
    let duration: TimeInterval
    let themeHex: UInt32
    let secondaryHex: UInt32
    let onScrub: (TimeInterval) -> Void
    let onSeek: (TimeInterval) -> Void

    @State private var dragProgress: TimeInterval?
    @State private var revealProgress: CGFloat = 0
    @State private var waveformOpacity: Double = 0

    private var analysisIdentity: UUID? { analysis?.identity }

    private var displayedProgress: TimeInterval {
        min(max(dragProgress ?? progress, 0), max(duration, 0))
    }

    var body: some View {
        GeometryReader { geometry in
            TimelineView(
                .animation(
                    minimumInterval: 1.0 / 60.0,
                    paused: analysis == nil || (revealProgress >= 1 && waveformOpacity >= 1)
                )
            ) { _ in
                Canvas(opaque: false, colorMode: .linear) { context, size in
                    drawWaveform(in: &context, size: size)
                }
            }
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0, coordinateSpace: .local)
                    .onChanged { value in
                        guard duration > 0, geometry.size.width > 0 else { return }
                        let fraction = min(max(value.location.x / geometry.size.width, 0), 1)
                        let target = duration * fraction
                        dragProgress = target
                        onScrub(target)
                    }
                    .onEnded { value in
                        guard duration > 0, geometry.size.width > 0 else {
                            dragProgress = nil
                            return
                        }
                        let fraction = min(max(value.location.x / geometry.size.width, 0), 1)
                        let target = duration * fraction
                        dragProgress = target
                        onScrub(target)
                        onSeek(target)
                        dragProgress = nil
                    }
            )
            .accessibilityElement()
            .accessibilityLabel("Playback waveform and spectrum")
            .accessibilityValue("\(Int(displayedProgress)) of \(Int(duration)) seconds")
            .accessibilityAddTraits(.isButton)
        }
        .frame(height: 88)
        .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
        .onAppear {
            beginWaveformReveal()
        }
        .onChange(of: analysisIdentity) { _, _ in
            beginWaveformReveal()
        }
        .onDisappear {
            revealProgress = 0
        }
    }

    private func drawWaveform(in context: inout GraphicsContext, size: CGSize) {
        guard duration > 0, size.width > 0, size.height > 0 else { return }

        let centerY = size.height * 0.5
        let progressFraction = min(max(displayedProgress / duration, 0), 1)

        // Always show a full-width white progress line while waveform data is
        // unavailable. It cross-fades into the waveform when cached analysis arrives.
        var fallbackLine = Path()
        fallbackLine.move(to: CGPoint(x: 0, y: centerY))
        fallbackLine.addLine(to: CGPoint(x: size.width, y: centerY))
        context.drawLayer { layer in
            layer.addFilter(.shadow(color: .white.opacity(0.25), radius: 2))
            layer.stroke(
                fallbackLine,
                with: .color(.white.opacity(0.82 * (1 - waveformOpacity))),
                lineWidth: 1.35
            )
        }

        guard let analysis else { return }
        let buckets = analysis.level(forPixelWidth: size.width)
        guard !buckets.isEmpty else { return }

        let maximumHalfHeight = min(size.height * 0.27, 23)
        let horizontalPhase = min(max(revealProgress / 0.48, 0), 1)
        let verticalPhase = min(max((revealProgress - 0.48) / 0.52, 0), 1)
        let verticalExpansion = verticalPhase * verticalPhase * (3 - 2 * verticalPhase)
        let halfRevealWidth = size.width * 0.5 * horizontalPhase
        let revealLeft = size.width * 0.5 - halfRevealWidth
        let revealRight = size.width * 0.5 + halfRevealWidth
        var playedPath = Path()
        var unplayedPath = Path()

        for index in buckets.indices {
            let bucket = buckets[index]
            let x = CGFloat(index) / CGFloat(buckets.count) * size.width
            guard x >= revealLeft, x <= revealRight else { continue }
            let positive = min(max(CGFloat(max(bucket.maximum, 0)), 0), 1) * maximumHalfHeight
            let negative = min(max(CGFloat(min(bucket.minimum, 0).magnitude), 0), 1) * maximumHalfHeight
            let top = max(centerY - positive, centerY - maximumHalfHeight)
            let bottom = min(centerY + negative, centerY + maximumHalfHeight)
            if x <= progressFraction * size.width {
                playedPath.move(to: CGPoint(x: x, y: top))
                playedPath.addLine(to: CGPoint(x: x, y: max(top + 1, bottom)))
            } else {
                unplayedPath.move(to: CGPoint(x: x, y: top))
                unplayedPath.addLine(to: CGPoint(x: x, y: max(top + 1, bottom)))
            }
        }

        var waveformContext = context
        waveformContext.opacity = waveformOpacity
        waveformContext.translateBy(x: 0, y: centerY)
        waveformContext.scaleBy(x: 1, y: verticalExpansion)
        waveformContext.translateBy(x: 0, y: -centerY)
        var glowContext = waveformContext
        glowContext.addFilter(.shadow(color: .white.opacity(0.22), radius: 2.5))
        glowContext.stroke(playedPath, with: .color(.white), lineWidth: 1.25)
        glowContext.stroke(unplayedPath, with: .color(.white.opacity(0.75)), lineWidth: 1.25)

        // Retain the center-out reveal, but the waveform itself also has a real
        // zero-to-one alpha transition instead of appearing at full opacity.
        if revealProgress < 0.48 {
            let halfLineWidth = max(1, size.width * 0.5 * horizontalPhase)
            var centerLine = Path()
            centerLine.move(to: CGPoint(x: size.width * 0.5 - halfLineWidth, y: centerY))
            centerLine.addLine(to: CGPoint(x: size.width * 0.5 + halfLineWidth, y: centerY))
            waveformContext.drawLayer { layer in
                layer.addFilter(.shadow(color: .white.opacity(0.35), radius: 2.5))
                layer.stroke(centerLine, with: .color(.white.opacity(0.9)), lineWidth: 1.35)
            }
        }
    }

    private func beginWaveformReveal() {
        var transaction = Transaction()
        transaction.disablesAnimations = true
        withTransaction(transaction) {
            revealProgress = 0
            waveformOpacity = 0
        }
        guard analysis != nil else { return }
        withAnimation(.easeInOut(duration: 0.5)) {
            revealProgress = 1
        }
        withAnimation(.easeInOut(duration: 0.5)) {
            waveformOpacity = 1
        }
    }

}

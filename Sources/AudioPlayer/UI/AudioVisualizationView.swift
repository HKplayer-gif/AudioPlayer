import SwiftUI

private struct CachedWaveformPath {
    let identity: UUID
    let width: CGFloat
    let height: CGFloat
    let path: Path
}

struct AudioVisualizationView: View {
    let analysis: WaveformAnalysis?
    let progress: TimeInterval
    let duration: TimeInterval
    let themeHex: UInt32
    let secondaryHex: UInt32
    let beatPulseTimes: [TimeInterval]
    let isPlaying: Bool
    let isRenderingAllowed: Bool
    let onScrub: (TimeInterval) -> Void
    let onSeek: (TimeInterval) -> Void

    @State private var dragProgress: TimeInterval?
    @State private var revealStartedAt: Date?
    @State private var revealedAnalysisIdentity: UUID?
    @State private var revealIsAnimating = false
    @State private var cachedWaveformPath: CachedWaveformPath?

    private var analysisIdentity: UUID? { analysis?.identity }

    private var displayedProgress: TimeInterval {
        min(max(dragProgress ?? progress, 0), max(duration, 0))
    }

    var body: some View {
        GeometryReader { geometry in
            TimelineView(
                .animation(
                    minimumInterval: 0.1,
                    paused: !isRenderingAllowed
                        || duration <= 0
                        || (!revealIsAnimating && (!isPlaying || displayedProgress >= duration))
                )
            ) { timeline in
                Canvas(opaque: false, colorMode: .linear) { context, size in

                    drawWaveform(in: &context, size: size, date: timeline.date)

                }
            }
            // A new Canvas identity is inserted only when analysis data exists
            // or when a genuinely new analysis result replaces it.
            .id(analysisIdentity)
            .onAppear {
                rebuildWaveformPath(analysis: analysis, size: geometry.size)
                beginWaveformRevealIfNeeded(pixelWidth: geometry.size.width)
            }
            .onChange(of: analysisIdentity) { _, _ in
                rebuildWaveformPath(analysis: analysis, size: geometry.size)
                beginWaveformRevealIfNeeded(pixelWidth: geometry.size.width)
            }
            .onChange(of: geometry.size.width) { _, _ in
                rebuildWaveformPath(analysis: analysis, size: geometry.size)
                beginWaveformRevealIfNeeded(pixelWidth: geometry.size.width)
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
        .onDisappear {
            revealIsAnimating = false
        }
    }

    private func drawWaveform(in context: inout GraphicsContext, size: CGSize, date: Date) {
        guard duration > 0, size.width > 0, size.height > 0 else { return }

        let centerY = size.height * 0.5
        let progressFraction = min(max(displayedProgress / duration, 0), 1)

        // The reveal is vertical only: the waveform always spans the full width
        // and expands upward/downward from its centerline over 0.75 seconds.
        // If the reveal lifecycle has not started, render real data fully visible.
        let revealElapsed = revealStartedAt.map { max(0, date.timeIntervalSince($0)) } ?? .infinity
        let verticalLinear = min(revealElapsed / 0.75, 1)
        let verticalExpansion = 1 - pow(1 - verticalLinear, 3)
        let waveformOpacity = Double(verticalExpansion)

        let previousPulse = beatPulseTimes.last(where: { $0 <= displayedProgress })
        let pulseAge = isPlaying
            ? (previousPulse.map { displayedProgress - $0 } ?? .infinity)
            : .infinity
        let pulseEnvelope = pulseAge >= 0 && pulseAge < 0.32
            ? 1 - pulseAge / 0.32
            : 0.0

        // The same grayscale pulse/sheeen gradient is shared by the unplayed
        // waveform and unplayed centerline, so the line remains a real part of
        // the progress visualization even before waveform analysis is ready.
        let shineCenter = 1.18 - CGFloat(min(max(pulseAge / 0.32, 0), 1)) * 1.36
        let shineHalfWidth: CGFloat = 0.20
        let baseGray = Double(0x7F)
        let highlightGray = baseGray + (Double(0xBF) - baseGray) * pulseEnvelope
        let stops: [Gradient.Stop] = (0...8).map { index in
            let location = CGFloat(index) / 8
            let distance = abs(location - shineCenter) / shineHalfWidth
            let falloff = max(0, 1 - distance)
            let eased = falloff * falloff * (3 - 2 * falloff)
            let channel = UInt32((baseGray + (highlightGray - baseGray) * Double(eased)).rounded())
            let hex = (channel << 16) | (channel << 8) | channel
            return .init(color: Color(rgbHex: hex), location: location)
        }
        let sheen = Gradient(stops: stops)
        let unplayedStartX = progressFraction * size.width

        var playedCenterLine = Path()
        playedCenterLine.move(to: CGPoint(x: 0, y: centerY))
        playedCenterLine.addLine(to: CGPoint(x: unplayedStartX, y: centerY))
        var unplayedCenterLine = Path()
        unplayedCenterLine.move(to: CGPoint(x: unplayedStartX, y: centerY))
        unplayedCenterLine.addLine(to: CGPoint(x: size.width, y: centerY))
        var centerlineContext = context
        centerlineContext.addFilter(.shadow(color: .white.opacity(0.18), radius: 1.5))
        centerlineContext.stroke(playedCenterLine, with: .color(Color(rgbHex: 0xFFFFFF)), lineWidth: 0.8)
        if size.width - unplayedStartX > 0.5 {
            centerlineContext.stroke(
                unplayedCenterLine,
                with: .linearGradient(
                    sheen,
                    startPoint: CGPoint(x: unplayedStartX, y: centerY - size.height * 0.58),
                    endPoint: CGPoint(x: size.width, y: centerY + size.height * 0.58)
                ),
                lineWidth: 0.8
            )
        }

        // Keep the centerline and its progress/pulse feedback visible while
        // waveform analysis is pending or unavailable.
        guard let cached = cachedWaveformPath,
              cached.identity == analysisIdentity,
              abs(cached.width - size.width) < 0.5,
              abs(cached.height - size.height) < 0.5 else { return }

        var waveformContext = context
        waveformContext.opacity = waveformOpacity
        waveformContext.translateBy(x: 0, y: centerY)
        waveformContext.scaleBy(x: 1, y: verticalExpansion)
        waveformContext.translateBy(x: 0, y: -centerY)

        var playedContext = waveformContext
        playedContext.clip(to: Path(CGRect(x: 0, y: 0, width: unplayedStartX, height: size.height)))
        playedContext.addFilter(.shadow(color: .white.opacity(0.12), radius: 1.8))
        playedContext.stroke(cached.path, with: .color(Color(rgbHex: 0xFFFFFF)), lineWidth: 1.25)

        let unplayedWidth = size.width - unplayedStartX
        if unplayedWidth > 0.5 {
            var unplayedContext = waveformContext
            unplayedContext.clip(to: Path(CGRect(
                x: unplayedStartX,
                y: 0,
                width: unplayedWidth,
                height: size.height
            )))
            unplayedContext.addFilter(.shadow(color: .white.opacity(0.12), radius: 1.8))
            unplayedContext.stroke(
                cached.path,
                with: .linearGradient(
                    sheen,
                    startPoint: CGPoint(x: unplayedStartX, y: centerY - size.height * 0.58),
                    endPoint: CGPoint(x: size.width, y: centerY + size.height * 0.58)
                ),
                lineWidth: 1.25
            )
        }
    }

    private func rebuildWaveformPath(analysis: WaveformAnalysis?, size: CGSize) {

        guard let analysis, size.width > 0, size.height > 0 else {
            cachedWaveformPath = nil
            return
        }

        let buckets = analysis.level(forPixelWidth: size.width)
        guard !buckets.isEmpty else {
            cachedWaveformPath = nil
            return
        }

        let centerY = size.height * 0.5
        let maximumHalfHeight = min(size.height * 0.27, 23)
        var path = Path()
        for index in buckets.indices {
            let bucket = buckets[index]
            let x = CGFloat(index) / CGFloat(buckets.count) * size.width
            let positive = min(max(CGFloat(max(bucket.maximum, 0)), 0), 1) * maximumHalfHeight
            let negative =
                min(max(CGFloat(min(bucket.minimum, 0).magnitude), 0), 1) * maximumHalfHeight
            let top = max(centerY - positive, centerY - maximumHalfHeight)
            let bottom = min(centerY + negative, centerY + maximumHalfHeight)
            path.move(to: CGPoint(x: x, y: top))
            path.addLine(to: CGPoint(x: x, y: max(top + 1, bottom)))
        }

        cachedWaveformPath = CachedWaveformPath(
            identity: analysis.identity,
            width: size.width,
            height: size.height,
            path: path
        )

    }

    private func beginWaveformRevealIfNeeded(pixelWidth: CGFloat) {
        guard let analysis,
              !analysis.level(forPixelWidth: max(pixelWidth, 1)).isEmpty,
              revealedAnalysisIdentity != analysis.identity else { return }

        let identity = analysis.identity
        revealedAnalysisIdentity = identity
        revealStartedAt = Date()
        revealIsAnimating = true

        // Keep TimelineView alive for the full reveal even if playback is
        // paused or the playhead is already at the end of the track.
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(780))
            guard revealedAnalysisIdentity == identity else { return }
            revealIsAnimating = false
        }
    }

}

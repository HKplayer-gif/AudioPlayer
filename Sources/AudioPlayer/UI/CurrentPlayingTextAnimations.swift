import SwiftUI

/// A restrained entrance that preserves native Text shaping, kerning, wrapping,
/// and baseline metrics. The reveal key changes per track, not per metadata value,
/// so asynchronous metadata updates cannot restart fields out of sequence.
struct CurrentPlayingSplitText: View {
    @Environment(\.visualStyleContext) private var visualStyle
    let text: String
    var maxLines: Int = 1
    var revealDelay: Double = 0
    var revealKey: String

    @State private var hasRevealed = false

    var body: some View {
        Text(verbatim: text)
            .lineLimit(maxLines)
            .opacity(visualStyle.motion.allowsDecorativeMotion ? (hasRevealed ? 1 : 0) : 1)
            .offset(y: visualStyle.motion.allowsDecorativeMotion && !hasRevealed ? 10 : 0)
            .animation(.easeOut(duration: 0.42), value: hasRevealed)
            .task(id: "\(revealKey)|\(visualStyle.motion.allowsDecorativeMotion)|\(maxLines)|\(revealDelay)") {
            guard visualStyle.motion.allowsDecorativeMotion else {
                hasRevealed = true
                return
            }
            hasRevealed = false
            if revealDelay > 0 {
                try? await Task.sleep(for: .seconds(revealDelay))
            }
            guard !Task.isCancelled else { return }
            hasRevealed = true
        }
    }
}


/// Delays a complete metadata value (including animated BPM content) on the
/// same per-track reveal timeline used by CurrentPlayingSplitText.
struct CurrentPlayingReveal<Content: View>: View {
    @Environment(\.visualStyleContext) private var visualStyle
    let revealKey: String
    let delay: Double
    @ViewBuilder var content: (Bool) -> Content

    @State private var hasRevealed = false

    var body: some View {
        content(hasRevealed || !visualStyle.motion.allowsDecorativeMotion)
            .opacity(visualStyle.motion.allowsDecorativeMotion ? (hasRevealed ? 1 : 0) : 1)
            .offset(y: visualStyle.motion.allowsDecorativeMotion && !hasRevealed ? 10 : 0)
            .animation(.easeOut(duration: 0.42), value: hasRevealed)
            .task(id: "\(revealKey)|\(visualStyle.motion.allowsDecorativeMotion)|\(delay)") {
                guard visualStyle.motion.allowsDecorativeMotion else {
                    hasRevealed = true
                    return
                }
                hasRevealed = false
                if delay > 0 {
                    try? await Task.sleep(for: .seconds(delay))
                }
                guard !Task.isCancelled else { return }
                hasRevealed = true
            }
    }
}


/// Count-up number with a 30 Hz ceiling: even a three-second animation emits
/// no more than about 90 visible updates. New targets continue from the current
/// interpolated value rather than restarting on every small speed adjustment.
struct CountUpNumberText: View {
    @Environment(AppController.self) private var appController
    let value: Double
    var initialDelay: Double = 0.25
    var isRevealed: Bool = true

    @State private var hasStartedOnce = false
    @State private var fromValue = 0.0
    @State private var animationTarget = 0.0
    @State private var animationStart = Date()
    @State private var isAnimating = false

    var body: some View {
        TimelineView(.animation(
            minimumInterval: 1.0 / 30.0,
            paused: !isAnimating || !appController.isVisualWorkAllowed
        )) { context in
            let elapsed = context.date.timeIntervalSince(animationStart)
            let duration = Self.duration(for: abs(animationTarget - fromValue))
            let progress = min(max(elapsed / duration, 0), 1)
            let eased = 1 - pow(1 - progress, 3)
            let displayed = fromValue + (animationTarget - fromValue) * eased

            Text(String(format: "%.1f", displayed))
                .monospacedDigit()
        }
        .task(id: "\(value)|\(isRevealed)") {
            guard isRevealed else { return }
            if !hasStartedOnce, initialDelay > 0 {
                try? await Task.sleep(for: .seconds(initialDelay))
                guard !Task.isCancelled else { return }
            }
            hasStartedOnce = true
            let now = Date()
            let current = displayedValue(at: now)
            let nextDuration = Self.duration(for: abs(value - current))
            fromValue = current
            animationTarget = value
            animationStart = now
            isAnimating = true

            try? await Task.sleep(for: .seconds(nextDuration))
            guard !Task.isCancelled else { return }
            fromValue = value
            animationTarget = value
            isAnimating = false
        }
    }

    private func displayedValue(at date: Date) -> Double {
        guard isAnimating else { return animationTarget }
        let duration = Self.duration(for: abs(animationTarget - fromValue))
        let progress = min(max(date.timeIntervalSince(animationStart) / duration, 0), 1)
        let eased = 1 - pow(1 - progress, 3)
        return fromValue + (animationTarget - fromValue) * eased
    }

    private static func duration(for distance: Double) -> Double {
        min(3.0, max(0.55, 0.65 + log10(distance + 1) * 0.72))
    }
}

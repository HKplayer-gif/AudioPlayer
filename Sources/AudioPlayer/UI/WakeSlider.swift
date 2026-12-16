import SwiftUI
@preconcurrency import AppKit

/// Uses the native Slider unchanged while enhanced animation is disabled.
/// When enabled, it renders the Wake Slider interaction natively in SwiftUI.
struct WakeSlider: View {
    @Environment(\.visualStyleContext) private var visualStyle

    @Binding private var value: Double
    private let range: ClosedRange<Double>
    private let step: Double?
    private let fineStep: Double?
    private let visualUnit: Double?
    private let showsStepMarkers: Bool
    private let accessibilityLabel: String
    private let onEditingChanged: (Bool) -> Void

    init(
        value: Binding<Double>,
        in range: ClosedRange<Double>,
        step: Double? = nil,
        fineStep: Double? = nil,
        visualUnit: Double? = nil,
        showsStepMarkers: Bool = true,
        accessibilityLabel: String = "Value",
        onEditingChanged: @escaping (Bool) -> Void = { _ in }
    ) {
        _value = value
        self.range = range
        self.step = step
        self.fineStep = fineStep
        self.visualUnit = visualUnit
        self.showsStepMarkers = showsStepMarkers
        self.accessibilityLabel = accessibilityLabel
        self.onEditingChanged = onEditingChanged
    }

    @ViewBuilder
    var body: some View {
        if visualStyle.usesEnhancedAppearance {
            WakeSliderBars(
                value: $value,
                range: range,
                step: step,
                fineStep: fineStep,
                visualUnit: visualUnit,
                accessibilityLabel: accessibilityLabel,
                onEditingChanged: onEditingChanged
            )
        } else if let step, showsStepMarkers {
            Slider(
                value: $value,
                in: range,
                step: step,
                onEditingChanged: onEditingChanged
            )
            .accessibilityLabel(accessibilityLabel)
        } else if let step {
            Slider(
                value: Binding(
                    get: { value },
                    set: { value = snapped($0, step: step) }
                ),
                in: range,
                onEditingChanged: onEditingChanged
            )
            .accessibilityLabel(accessibilityLabel)
        } else {
            Slider(
                value: $value,
                in: range,
                onEditingChanged: onEditingChanged
            )
            .accessibilityLabel(accessibilityLabel)
        }
    }

    private func snapped(_ candidate: Double, step: Double) -> Double {
        let bounded = min(max(candidate, range.lowerBound), range.upperBound)
        guard step > 0 else { return bounded }
        let stepped = ((bounded - range.lowerBound) / step).rounded() * step
            + range.lowerBound
        return min(max(stepped, range.lowerBound), range.upperBound)
    }
}

private struct WakeSliderBars: View {
    @Environment(\.isEnabled) private var isEnabled

    @Binding var value: Double
    let range: ClosedRange<Double>
    let step: Double?
    let fineStep: Double?
    let visualUnit: Double?
    let accessibilityLabel: String
    let onEditingChanged: (Bool) -> Void

    private let trackHeight: CGFloat = 25
    private let restHeight: CGFloat = 5.5

    @State private var isDragging = false
    @State private var previousX: CGFloat?
    @State private var previousTime: TimeInterval?
    @State private var wakeStrength: CGFloat = 0
    @State private var wakeDirection: CGFloat = 1
    @State private var dragAnchorX: CGFloat?
    @State private var dragAnchorValue: Double?
    @State private var dragRawValue: Double?
    @State private var isFineAdjustment = false

    private var progress: CGFloat {
        guard range.upperBound > range.lowerBound else { return 0 }
        let fraction = (value - range.lowerBound) / (range.upperBound - range.lowerBound)
        return CGFloat(min(max(fraction, 0), 1))
    }

    /// Visual segments are deliberately coarser than the interaction step.
    /// A partially filled segment still communicates the fine-grained value.
    private var barCount: Int {
        let span = range.upperBound - range.lowerBound
        guard let visualUnit, visualUnit > 0 else { return 24 }
        return max(1, min(64, Int(ceil(span / visualUnit))))
    }

    private var keyboardStep: Double {
        if let step, step > 0 { return step }
        return max((range.upperBound - range.lowerBound) / 100, 0.01)
    }

    var body: some View {
        GeometryReader { geometry in
            let count = barCount
            let gap: CGFloat = 1.5
            let barWidth = max(1, (geometry.size.width - CGFloat(count - 1) * gap) / CGFloat(count))
            let segmentPosition = progress * CGFloat(count)

            HStack(alignment: .center, spacing: gap) {
                ForEach(0..<count, id: \.self) { index in
                    let distance = (CGFloat(index) + 0.5 - segmentPosition) * wakeDirection
                    let reach: CGFloat = distance < 0 ? 7.5 : 4.5
                    let lift: CGFloat = abs(distance) < reach
                        ? wakeStrength * pow(cos(.pi * distance / (2 * reach)), 2)
                        : 0
                    let height = restHeight + lift * (trackHeight - restHeight)
                    let fillFraction = min(max(segmentPosition - CGFloat(index), 0), 1)

                    RoundedRectangle(cornerRadius: 2.2, style: .continuous)
                        .fill(Color.white.opacity(0.22))
                        .overlay(alignment: .leading) {
                            RoundedRectangle(cornerRadius: 2.2, style: .continuous)
                                .fill(Color.white)
                                .frame(width: barWidth * fillFraction)
                        }
                        .frame(width: max(3, barWidth), height: height)
                        .frame(maxHeight: trackHeight)
                        .animation(
                            .interactiveSpring(response: 0.18, dampingFraction: 0.76),
                            value: height
                        )
                        .animation(.linear(duration: 0.045), value: fillFraction)
                }
            }
            .frame(height: trackHeight)
            .frame(maxHeight: .infinity)
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0, coordinateSpace: .local)
                    .onChanged { drag in
                        updateDrag(drag, width: geometry.size.width)
                    }
                    .onEnded { _ in
                        finishDrag()
                    }
            )
        }
        .frame(height: trackHeight + 4)
        .opacity(isEnabled ? 1 : 0.45)
        .focusable(isEnabled)
        .focusEffectDisabled()
        .onKeyPress(.leftArrow) {
            adjust(by: -keyboardStep)
            return .handled
        }
        .onKeyPress(.downArrow) {
            adjust(by: -keyboardStep)
            return .handled
        }
        .onKeyPress(.rightArrow) {
            adjust(by: keyboardStep)
            return .handled
        }
        .onKeyPress(.upArrow) {
            adjust(by: keyboardStep)
            return .handled
        }
        .accessibilityElement()
        .accessibilityLabel(accessibilityLabel)
        .accessibilityValue(value.formatted())
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment:
                adjust(by: keyboardStep)
            case .decrement:
                adjust(by: -keyboardStep)
            @unknown default:
                break
            }
        }
    }

    private func updateDrag(_ drag: DragGesture.Value, width: CGFloat) {
        guard isEnabled, width > 0 else { return }

        if !isDragging {
            isDragging = true
            onEditingChanged(true)
        }

        let x = min(max(drag.location.x, 0), width)
        let now = drag.time.timeIntervalSinceReferenceDate
        let shiftHeld = NSApp.currentEvent?.modifierFlags.contains(.shift)
            ?? NSEvent.modifierFlags.contains(.shift)

        if dragAnchorX == nil {
            dragAnchorX = x
            dragAnchorValue = value
            dragRawValue = value
            isFineAdjustment = shiftHeld
        } else if shiftHeld != isFineAdjustment {
            // Re-anchor when Shift changes mid-drag so the value never jumps.
            dragAnchorX = x
            dragAnchorValue = dragRawValue ?? value
            isFineAdjustment = shiftHeld
        }

        if let previousX, let previousTime {
            let delta = x - previousX
            let elapsed = max(now - previousTime, 1.0 / 240.0)
            let percentPerSecond = Double(abs(delta) / width) * 100 / elapsed
            let rawAmplitude = min(max(percentPerSecond / 320.0, 0.0), 1.0)
            let amplitude = CGFloat(
                rawAmplitude * rawAmplitude * (3.0 - 2.0 * rawAmplitude)
            )

            withAnimation(.interactiveSpring(response: 0.16, dampingFraction: 0.72)) {
                wakeStrength = amplitude
                if abs(delta) > 0.1 {
                    wakeDirection = delta > 0 ? 1 : -1
                }
            }
        }

        previousX = x
        previousTime = now

        let span = range.upperBound - range.lowerBound
        let rawValue: Double
        if shiftHeld, let anchorX = dragAnchorX, let anchorValue = dragAnchorValue {
            rawValue = anchorValue + Double((x - anchorX) / width) * span * 0.1
        } else {
            let fraction = Double(x / width)
            rawValue = range.lowerBound + fraction * span
        }
        dragRawValue = rawValue
        value = snapped(rawValue, step: shiftHeld ? (fineStep ?? step) : step)
    }

    private func finishDrag() {
        guard isDragging else { return }
        isDragging = false
        previousX = nil
        previousTime = nil
        dragAnchorX = nil
        dragAnchorValue = nil
        dragRawValue = nil
        isFineAdjustment = false
        onEditingChanged(false)

        withAnimation(.easeOut(duration: 0.42)) {
            wakeStrength = 0
        }
    }

    private func adjust(by amount: Double) {
        guard isEnabled else { return }
        value = snapped(value + amount, step: step)
    }

    private func snapped(_ candidate: Double, step: Double?) -> Double {
        let bounded = min(max(candidate, range.lowerBound), range.upperBound)
        guard let step, step > 0 else { return bounded }
        let stepped = ((bounded - range.lowerBound) / step).rounded() * step
            + range.lowerBound
        return min(max(stepped, range.lowerBound), range.upperBound)
    }
}

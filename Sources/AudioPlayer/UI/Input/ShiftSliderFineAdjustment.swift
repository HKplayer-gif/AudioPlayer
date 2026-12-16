import SwiftUI
@preconcurrency import AppKit

/// Adds Shift-drag fine adjustment to a native macOS Slider without changing
/// its appearance or intercepting ordinary mouse interaction.
struct ShiftSliderFineAdjustment: NSViewRepresentable {
    @Binding var value: Double
    let range: ClosedRange<Double>
    let step: Double?

    func makeCoordinator() -> Coordinator {
        Coordinator(value: $value, range: range, step: step)
    }

    func makeNSView(context: Context) -> ShiftSliderCaptureView {
        let view = ShiftSliderCaptureView()
        context.coordinator.captureView = view
        context.coordinator.installMonitorIfNeeded()
        return view
    }

    func updateNSView(_ view: ShiftSliderCaptureView, context: Context) {
        context.coordinator.value = $value
        context.coordinator.range = range
        context.coordinator.step = step
        context.coordinator.captureView = view
    }

    static func dismantleNSView(_ view: ShiftSliderCaptureView, coordinator: Coordinator) {
        coordinator.removeMonitor()
    }

    @MainActor
    final class Coordinator {
        var value: Binding<Double>
        var range: ClosedRange<Double>
        var step: Double?
        weak var captureView: ShiftSliderCaptureView?
        private var monitor: Any?
        private var isTrackingFineDrag = false
        private var previousX: CGFloat?
        private var fineRawValue: Double?

        init(value: Binding<Double>, range: ClosedRange<Double>, step: Double?) {
            self.value = value
            self.range = range
            self.step = step
        }

        func installMonitorIfNeeded() {
            guard monitor == nil else { return }
            monitor = NSEvent.addLocalMonitorForEvents(
                matching: [.leftMouseDown, .leftMouseDragged, .leftMouseUp]
            ) { [weak self] event in
                let shouldSuppress = MainActor.assumeIsolated {
                    self?.handle(event) ?? false
                }
                return shouldSuppress ? nil : event
            }
        }

        private func handle(_ event: NSEvent) -> Bool {
            guard let view = captureView,
                  let window = view.window,
                  event.window === window else { return false }
            // A nil source view tells NSView to interpret the point in the
            // window's base coordinate space, matching locationInWindow.
            let point = view.convert(event.locationInWindow, from: nil)
            let trackingBounds = view.bounds.insetBy(dx: 0, dy: -8)

            if event.type == .leftMouseDown,
               trackingBounds.contains(point),
               event.modifierFlags.contains(.shift) {
                isTrackingFineDrag = true
                previousX = point.x
                fineRawValue = value.wrappedValue
                return true
            }

            if event.type == .leftMouseDragged {
                if !isTrackingFineDrag,
                   trackingBounds.contains(point),
                   event.modifierFlags.contains(.shift) {
                    isTrackingFineDrag = true
                    previousX = point.x
                    fineRawValue = value.wrappedValue
                    return true
                }
                if isTrackingFineDrag {
                    if let previousX, view.bounds.width > 0 {
                        let delta = point.x - previousX
                        let fineDelta = Double(delta / view.bounds.width)
                            * (range.upperBound - range.lowerBound) * 0.1
                        let rawValue = min(
                            max((fineRawValue ?? value.wrappedValue) + fineDelta, range.lowerBound),
                            range.upperBound
                        )
                        fineRawValue = rawValue
                        if let step, step > 0 {
                            let snapped = range.lowerBound
                                + ((rawValue - range.lowerBound) / step).rounded() * step
                            value.wrappedValue = min(max(snapped, range.lowerBound), range.upperBound)
                        } else {
                            value.wrappedValue = rawValue
                        }
                    }
                    previousX = point.x
                    return true
                }
            }

            if event.type == .leftMouseUp, isTrackingFineDrag {
                isTrackingFineDrag = false
                previousX = nil
                fineRawValue = nil
                return true
            }
            return false
        }

        func removeMonitor() {
            if let monitor { NSEvent.removeMonitor(monitor) }
            monitor = nil
            isTrackingFineDrag = false
            previousX = nil
            fineRawValue = nil
        }
    }
}

@MainActor
final class ShiftSliderCaptureView: NSView {
    override func hitTest(_ point: NSPoint) -> NSView? { nil }
}

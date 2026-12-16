@preconcurrency import AppKit
import SwiftUI

struct PointerEventCaptureView: NSViewRepresentable {
    let isActive: Bool
    let onMove: (CGPoint) -> Void
    let onClick: (CGPoint) -> Void
    let onExit: () -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(onMove: onMove, onClick: onClick, onExit: onExit)
    }

    func makeNSView(context: Context) -> PassivePointerCaptureView {
        let view = PassivePointerCaptureView()
        context.coordinator.captureView = view
        view.onWindowChange = { [weak coordinator = context.coordinator] window in
            coordinator?.updateWindow(window)
        }
        view.onExit = { [weak coordinator = context.coordinator] in
            coordinator?.onExit()
        }
        view.onPointerEntered = { [weak coordinator = context.coordinator] point in
            coordinator?.pointerEntered(point)
        }
        return view
    }

    func updateNSView(_ view: PassivePointerCaptureView, context: Context) {
        context.coordinator.onMove = onMove
        context.coordinator.onClick = onClick
        context.coordinator.onExit = onExit
        context.coordinator.captureView = view
        view.onExit = { [weak coordinator = context.coordinator] in
            coordinator?.onExit()
        }
        view.onPointerEntered = { [weak coordinator = context.coordinator] point in
            coordinator?.pointerEntered(point)
        }
        context.coordinator.updateWindow(view.window)
        context.coordinator.setActive(isActive)
    }

    static func dismantleNSView(_ view: PassivePointerCaptureView, coordinator: Coordinator) {
        coordinator.removeMonitor()
    }

    @MainActor
    final class Coordinator {
        var onMove: (CGPoint) -> Void
        var onClick: (CGPoint) -> Void
        var onExit: () -> Void
        weak var captureView: PassivePointerCaptureView?
        private var monitor: Any?
        private weak var monitoredWindow: NSWindow?
        private var originalAcceptsMouseMovedEvents: Bool?
        private var isActive = false
        private var pendingPointerPoint: CGPoint?
        private var isPointerDeliveryScheduled = false

        init(
            onMove: @escaping (CGPoint) -> Void,
            onClick: @escaping (CGPoint) -> Void,
            onExit: @escaping () -> Void
        ) {
            self.onMove = onMove
            self.onClick = onClick
            self.onExit = onExit
        }

        func pointerEntered(_ point: CGPoint) {
            schedulePointerMove(point)
        }

        // Mouse events can arrive much faster than SwiftUI can commit view updates.
        // Coalesce them to the latest position once per main-queue turn instead of
        // invalidating the Canvas and glow layers from inside the event monitor.
        private func schedulePointerMove(_ point: CGPoint) {
            guard isActive else { return }
            pendingPointerPoint = point
            guard !isPointerDeliveryScheduled else { return }
            isPointerDeliveryScheduled = true
            DispatchQueue.main.async { [weak self] in
                guard let self else { return }
                self.isPointerDeliveryScheduled = false
                guard self.isActive, let latestPoint = self.pendingPointerPoint else { return }
                self.pendingPointerPoint = nil
                self.onMove(latestPoint)
            }
        }

        private func flushPendingPointerMove(_ point: CGPoint) {
            pendingPointerPoint = nil
            onMove(point)
        }

        func setActive(_ active: Bool) {
            guard active != isActive else {
                updateWindow(captureView?.window)
                return
            }
            isActive = active
            if active {
                updateWindow(captureView?.window)
                installMonitorIfNeeded()
                refreshPointerLocation()
            } else {
                removeMonitor()
                onExit()
            }
        }

        func installMonitorIfNeeded() {
            guard monitor == nil, isActive else { return }
            let mask: NSEvent.EventTypeMask = [
                .mouseMoved, .leftMouseDragged, .rightMouseDragged, .otherMouseDragged,
                .leftMouseDown, .rightMouseDown, .otherMouseDown
            ]
            monitor = NSEvent.addLocalMonitorForEvents(matching: mask) { [weak self] event in
                MainActor.assumeIsolated {
                    self?.handle(event)
                }
                return event
            }
        }

        func updateWindow(_ window: NSWindow?) {
            guard monitoredWindow !== window else {
                if isActive, let window, originalAcceptsMouseMovedEvents == nil {
                    originalAcceptsMouseMovedEvents = window.acceptsMouseMovedEvents
                    window.acceptsMouseMovedEvents = true
                }
                return
            }
            restoreMouseMovedEvents()
            monitoredWindow = window
            guard isActive, let window else { return }
            originalAcceptsMouseMovedEvents = window.acceptsMouseMovedEvents
            window.acceptsMouseMovedEvents = true
        }

        private func refreshPointerLocation() {
            guard isActive, let view = captureView, let window = view.window else {
                onExit()
                return
            }
            let windowPoint = window.convertPoint(fromScreen: NSEvent.mouseLocation)
            let point = view.convert(windowPoint, from: nil)
            guard view.bounds.contains(point) else {
                onExit()
                return
            }
            schedulePointerMove(point)
        }

        private func handle(_ event: NSEvent) {

            guard isActive,
                let view = captureView,
                let window = view.window
            else { return }
            if let eventWindow = event.window, eventWindow !== window { return }
            let windowPoint: CGPoint
            if event.window != nil {
                windowPoint = event.locationInWindow
            } else {
                windowPoint = window.convertPoint(fromScreen: NSEvent.mouseLocation)
            }
            let point = view.convert(windowPoint, from: nil)
            guard view.bounds.contains(point) else {
                onExit()
                return
            }
            switch event.type {
            case .mouseMoved, .leftMouseDragged, .rightMouseDragged, .otherMouseDragged:
                schedulePointerMove(point)
            case .leftMouseDown, .rightMouseDown, .otherMouseDown:
                flushPendingPointerMove(point)
                onClick(point)
            default:
                break
            }

        }

        private func restoreMouseMovedEvents() {
            if let originalAcceptsMouseMovedEvents, let monitoredWindow,
               monitoredWindow.acceptsMouseMovedEvents {
                // Restore only while the window still has the value this bridge set.
                monitoredWindow.acceptsMouseMovedEvents = originalAcceptsMouseMovedEvents
            }
            originalAcceptsMouseMovedEvents = nil
            monitoredWindow = nil
        }

        func removeMonitor() {
            if let monitor { NSEvent.removeMonitor(monitor) }
            monitor = nil
            pendingPointerPoint = nil
            isPointerDeliveryScheduled = false
            restoreMouseMovedEvents()
            isActive = false
        }
    }
}

final class PassivePointerCaptureView: NSView {
    var onWindowChange: ((NSWindow?) -> Void)?
    var onExit: (() -> Void)?
    var onPointerEntered: ((CGPoint) -> Void)?
    private var pointerTrackingArea: NSTrackingArea?
    override var isFlipped: Bool { true }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        onWindowChange?(window)
    }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        if let pointerTrackingArea {
            removeTrackingArea(pointerTrackingArea)
        }
        let tracking = NSTrackingArea(
            rect: .zero,
            options: [.mouseEnteredAndExited, .mouseMoved, .activeAlways, .inVisibleRect],
            owner: self,
            userInfo: nil
        )
        addTrackingArea(tracking)
        pointerTrackingArea = tracking
    }

    override func mouseEntered(with event: NSEvent) {
        let point = convert(event.locationInWindow, from: nil)
        guard bounds.contains(point) else { return }
        // Re-seed the effect immediately when the pointer re-enters the detail surface.
        // This complements the local event monitor, whose first move can arrive later.
        // The coordinate is consumed by the coordinator through the existing move callback.
        onPointerEntered?(point)
    }

    override func mouseExited(with event: NSEvent) {
        let point = convert(event.locationInWindow, from: nil)
        // Tracking areas can report an exit when an overlapping child view takes over.
        // Only fade when the pointer has actually left this view's bounds.
        guard !bounds.contains(point) else { return }
        onExit?()
    }

    override func hitTest(_ point: NSPoint) -> NSView? { nil }
}

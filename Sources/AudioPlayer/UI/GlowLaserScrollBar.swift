import SwiftUI
import AppKit

/// Replaces only the drawing of the native vertical scroller in Animation mode.
/// AppKit continues to own scrolling, hit testing, dragging, wheel input and paging.
@MainActor
private final class GlowLaserScroller: NSScroller {
    var usesLaserAppearance = true
    var glowColor = NSColor.white
    var originalScrollerStyle: NSScroller.Style = .overlay
    var originalHasVerticalScroller = true
    var originalAutohidesScrollers = true

    override class var isCompatibleWithOverlayScrollers: Bool { true }

    override func drawKnobSlot(in slotRect: NSRect, highlight flag: Bool) {
        guard usesLaserAppearance else {
            super.drawKnobSlot(in: slotRect, highlight: flag)
            return
        }

        let trackRect = NSRect(
            x: slotRect.midX - 0.55,
            y: slotRect.minY + 2,
            width: 1.1,
            height: max(0, slotRect.height - 4)
        )
        guard !trackRect.isEmpty else { return }

        NSGraphicsContext.saveGraphicsState()
        let track = NSBezierPath(roundedRect: trackRect, xRadius: 0.55, yRadius: 0.55)
        let shadow = NSShadow()
        shadow.shadowColor = glowColor.withAlphaComponent(0.24)
        shadow.shadowBlurRadius = 4
        shadow.set()
        glowColor.withAlphaComponent(0.20).setFill()
        track.fill()
        NSGraphicsContext.restoreGraphicsState()
    }

    override func drawKnob() {
        guard usesLaserAppearance else {
            super.drawKnob()
            return
        }

        let knobRect = rect(for: .knob)
        guard !knobRect.isEmpty else { return }

        let centerX = knobRect.midX
        let bodyWidth: CGFloat = 2.6
        let bodyRect = NSRect(
            x: centerX - bodyWidth / 2,
            y: knobRect.minY + 2,
            width: bodyWidth,
            height: max(5, knobRect.height - 4)
        )
        let orbHeight = min(18, max(10, knobRect.height * 0.24))
        let orbRect = NSRect(
            x: centerX - 3.4,
            y: knobRect.midY - orbHeight / 2,
            width: 6.8,
            height: orbHeight
        )

        NSGraphicsContext.saveGraphicsState()

        let orbShadow = NSShadow()
        orbShadow.shadowColor = glowColor.withAlphaComponent(0.64)
        orbShadow.shadowBlurRadius = 7
        orbShadow.set()
        glowColor.withAlphaComponent(0.28).setFill()
        NSBezierPath(ovalIn: orbRect).fill()

        let bodyShadow = NSShadow()
        bodyShadow.shadowColor = glowColor.withAlphaComponent(0.58)
        bodyShadow.shadowBlurRadius = 5
        bodyShadow.set()
        glowColor.withAlphaComponent(0.92).setFill()
        NSBezierPath(roundedRect: bodyRect, xRadius: 1.3, yRadius: 1.3).fill()

        glowColor.withAlphaComponent(0.82).setFill()
        let coreRect = NSRect(x: centerX - 0.55, y: bodyRect.minY + 2, width: 1.1, height: max(1, bodyRect.height - 4))
        NSBezierPath(roundedRect: coreRect, xRadius: 0.55, yRadius: 0.55).fill()

        NSGraphicsContext.restoreGraphicsState()
    }
}

@MainActor
final class ScrollViewLaserProbeView: NSView {
    var isEnabled = false
    var glowColorHex: UInt32 = 0xFFF0D0
    private var attachRetryScheduled = false
    private weak var lastAttachedScrollView: NSScrollView?
    private var didLogMissingScrollView = false

    override func viewDidMoveToSuperview() {
        super.viewDidMoveToSuperview()
        updateAncestorScrollView()
        scheduleHierarchyRetry()
    }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        updateAncestorScrollView()
        scheduleHierarchyRetry()
    }

    override func layout() {
        super.layout()
        updateAncestorScrollView()
    }

    private func scheduleHierarchyRetry() {
        guard !attachRetryScheduled else { return }
        attachRetryScheduled = true
        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            self.attachRetryScheduled = false
            self.updateAncestorScrollView()
        }
    }

    func configure(isEnabled: Bool, glowColorHex: UInt32) {
        self.isEnabled = isEnabled
        self.glowColorHex = glowColorHex & 0xFFFFFF
        updateAncestorScrollView()
    }

    private func updateAncestorScrollView() {
        var candidate = superview
        while let view = candidate {
            if let scrollView = view as? NSScrollView {
                attach(to: scrollView)
                return
            }
            candidate = view.superview
        }

        // SwiftUI can host a representable in a sibling hosting view rather
        // than directly below NSScrollView. In that case, locate the visible
        // scroll view in this window instead of silently leaving the native
        // scroller untouched.
        guard let contentView = window?.contentView else { return }
        let candidates = descendantScrollViews(in: contentView).filter {
            !$0.isHidden && $0.frame.height > 80 && $0.hasVerticalScroller
        }
        if let scrollView = candidates.max(by: {
            ($0.frame.width * $0.frame.height) < ($1.frame.width * $1.frame.height)
        }) {
            attach(to: scrollView)
        } else if !didLogMissingScrollView {
            didLogMissingScrollView = true
            NSLog("AudioPlayer LaserScroller: no visible vertical NSScrollView found in the current window.")
        }
    }

    private func descendantScrollViews(in view: NSView) -> [NSScrollView] {
        var found: [NSScrollView] = []
        for child in view.subviews {
            if let scrollView = child as? NSScrollView {
                found.append(scrollView)
            }
            found.append(contentsOf: descendantScrollViews(in: child))
        }
        return found
    }

    private func attach(to scrollView: NSScrollView) {
        if lastAttachedScrollView !== scrollView {
            NSLog("AudioPlayer LaserScroller: attached to NSScrollView (frame=%@, document=%@).", NSStringFromRect(scrollView.frame), NSStringFromRect(scrollView.documentView?.frame ?? .zero))
            lastAttachedScrollView = scrollView
        }
        update(scrollView)
    }

    private func update(_ scrollView: NSScrollView) {
        if isEnabled {
            let color = NSColor(
                srgbRed: CGFloat((glowColorHex >> 16) & 0xFF) / 255,
                green: CGFloat((glowColorHex >> 8) & 0xFF) / 255,
                blue: CGFloat(glowColorHex & 0xFF) / 255,
                alpha: 1
            )

            let scroller: GlowLaserScroller
            if let existing = scrollView.verticalScroller as? GlowLaserScroller {
                scroller = existing
            } else {
                scroller = GlowLaserScroller(frame: .zero)
                scroller.originalScrollerStyle = scrollView.scrollerStyle
                scroller.originalHasVerticalScroller = scrollView.hasVerticalScroller
                scroller.originalAutohidesScrollers = scrollView.autohidesScrollers
                scrollView.verticalScroller = scroller
            }
            scrollView.hasVerticalScroller = true
            scrollView.autohidesScrollers = false
            scrollView.scrollerStyle = .overlay
            scroller.usesLaserAppearance = true
            scroller.glowColor = color
            scroller.scrollerStyle = .overlay
            scroller.isHidden = false
            scroller.alphaValue = 1
            scroller.needsDisplay = true
        } else if let existing = scrollView.verticalScroller as? GlowLaserScroller {
            let originalStyle = existing.originalScrollerStyle
            let originalHasScroller = existing.originalHasVerticalScroller
            let originalAutohides = existing.originalAutohidesScrollers
            let nativeScroller = NSScroller(frame: .zero)
            scrollView.verticalScroller = nativeScroller
            scrollView.scrollerStyle = originalStyle
            scrollView.hasVerticalScroller = originalHasScroller
            scrollView.autohidesScrollers = originalAutohides
        }
    }
}

struct GlowLaserScrollViewBridge: NSViewRepresentable {
    @Environment(AppController.self) private var appController

    func makeNSView(context: Context) -> ScrollViewLaserProbeView {
        let view = ScrollViewLaserProbeView(frame: .zero)
        view.configure(
            isEnabled: appController.isEnhancedAnimationEnabled,
            glowColorHex: appController.settings.animationGlowColorHex
        )
        return view
    }

    func updateNSView(_ nsView: ScrollViewLaserProbeView, context: Context) {
        nsView.configure(
            isEnabled: appController.isEnhancedAnimationEnabled,
            glowColorHex: appController.settings.animationGlowColorHex
        )
    }
}

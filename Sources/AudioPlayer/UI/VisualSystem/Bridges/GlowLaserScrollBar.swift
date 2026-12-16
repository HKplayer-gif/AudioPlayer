import SwiftUI
import AppKit

/// Replaces only the drawing of the native vertical scroller in Animation mode.
/// AppKit continues to own scrolling, hit testing, dragging, wheel input and paging.
@MainActor
private final class GlowLaserScroller: NSScroller {
    var usesLaserAppearance = true
    var glowColor = NSColor.white
    private var isHoveringKnob = false
    private var hoverTrackingArea: NSTrackingArea?

    override class var isCompatibleWithOverlayScrollers: Bool { true }

    override func updateTrackingAreas() {
        if let hoverTrackingArea {
            removeTrackingArea(hoverTrackingArea)
        }
        let tracking = NSTrackingArea(
            rect: bounds,
            options: [.mouseEnteredAndExited, .mouseMoved, .activeInKeyWindow, .inVisibleRect],
            owner: self,
            userInfo: nil
        )
        addTrackingArea(tracking)
        hoverTrackingArea = tracking
        super.updateTrackingAreas()
    }

    override func mouseEntered(with event: NSEvent) {
        updateKnobHover(from: event)
    }

    override func mouseMoved(with event: NSEvent) {
        updateKnobHover(from: event)
    }

    override func mouseExited(with event: NSEvent) {
        setKnobHover(false)
    }

    private func updateKnobHover(from event: NSEvent) {
        let point = convert(event.locationInWindow, from: nil)
        let hoverRect = rect(for: .knob).insetBy(dx: -5, dy: -1)
        setKnobHover(hoverRect.contains(point))
    }

    private func setKnobHover(_ hovered: Bool) {
        guard isHoveringKnob != hovered else { return }
        isHoveringKnob = hovered
        needsDisplay = true
    }

    override func drawKnobSlot(in slotRect: NSRect, highlight flag: Bool) {
        guard usesLaserAppearance else {
            super.drawKnobSlot(in: slotRect, highlight: flag)
            return
        }

        // The rail is one continuous, restrained line. Only the thumb gets
        // the layered laser bloom, so the track never looks like two handles.
        let trackRect = NSRect(
            x: slotRect.midX - 0.65,
            y: slotRect.minY + 1,
            width: 1.3,
            height: max(0, slotRect.height - 2)
        )
        guard !trackRect.isEmpty else { return }
        let path = NSBezierPath(roundedRect: trackRect, xRadius: 0.65, yRadius: 0.65)
        glowColor.withAlphaComponent(0.24).setFill()
        path.fill()

        NSGraphicsContext.saveGraphicsState()
        let shadow = NSShadow()
        shadow.shadowColor = glowColor.withAlphaComponent(0.18)
        shadow.shadowBlurRadius = 4
        shadow.set()
        path.fill()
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
        let width: CGFloat = 2.8
        let beamRect = NSRect(
            x: centerX - width / 2,
            y: knobRect.minY + 1,
            width: width,
            height: max(4, knobRect.height - 2)
        )
        let beam = NSBezierPath(
            roundedRect: beamRect,
            xRadius: width / 2,
            yRadius: width / 2
        )
        let intensity = isHoveringKnob ? 1.25 : 1.0

        NSGraphicsContext.saveGraphicsState()

        // Three nested shadow scales reproduce Laser Flow's layered halo:
        // diffuse outer bloom, medium haze, and a tight bright aura. No
        // particles, corner splashes, content overlays, or cursor-following.
        for layer in [
            (alpha: 0.16, blur: CGFloat(15)),
            (alpha: 0.28, blur: CGFloat(9)),
            (alpha: 0.46, blur: CGFloat(4.5))
        ] {
            let shadow = NSShadow()
            shadow.shadowColor = glowColor.withAlphaComponent(min(1, layer.alpha * intensity))
            shadow.shadowBlurRadius = layer.blur
            shadow.set()
            glowColor.withAlphaComponent(min(1, layer.alpha * intensity)).setFill()
            beam.fill()
        }

        // The solid core remains legible against the bloom.
        glowColor.withAlphaComponent(min(1, 0.88 * intensity)).setFill()
        beam.fill()

        NSGraphicsContext.restoreGraphicsState()
    }
}

@MainActor
final class ScrollViewLaserProbeView: NSView {
    var isEnabled = false
    var glowColorHex: UInt32 = 0xFFF0D0

    private var attachRetryScheduled = false
    private weak var attachedScrollView: NSScrollView?
    private weak var ownedScroller: GlowLaserScroller?
    private var originalVerticalScroller: NSScroller?
    private var originalScrollerStyle: NSScroller.Style?
    private var originalHasVerticalScroller: Bool?
    private var originalAutohidesScrollers: Bool?

    override func viewDidMoveToSuperview() {
        super.viewDidMoveToSuperview()
        updateAncestorScrollView()
        scheduleHierarchyRetry()
    }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        if window == nil {
            restoreAttachedScrollView()
        } else {
            updateAncestorScrollView()
            scheduleHierarchyRetry()
        }
    }

    override func viewWillMove(toSuperview newSuperview: NSView?) {
        if newSuperview == nil {
            restoreAttachedScrollView()
        }
        super.viewWillMove(toSuperview: newSuperview)
    }

    override func layout() {
        super.layout()
        updateAncestorScrollView()
    }

    func configure(isEnabled: Bool, glowColorHex: UInt32) {
        self.isEnabled = isEnabled
        self.glowColorHex = glowColorHex & 0xFFFFFF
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

    private func updateAncestorScrollView() {
        guard isEnabled else {
            restoreAttachedScrollView()
            return
        }

        var candidate = superview
        while let view = candidate {
            if let scrollView = view as? NSScrollView {
                attach(to: scrollView)
                return
            }
            candidate = view.superview
        }

        // SwiftUI background representables are sometimes siblings within the
        // document view. Bind only to the scroll view whose document owns us.
        guard let contentView = window?.contentView else { return }
        let matchingScrollViews = descendantScrollViews(in: contentView).compactMap { scrollView
            -> (NSScrollView, Int)? in
            guard let documentView = scrollView.documentView,
                  let distance = distance(toAncestor: documentView) else { return nil }
            return (scrollView, distance)
        }

        guard let nearest = matchingScrollViews.min(by: { $0.1 < $1.1 }) else {
            return
        }
        attach(to: nearest.0)
    }

    private func distance(toAncestor ancestor: NSView) -> Int? {
        var current: NSView? = self
        var distance = 0
        while let view = current {
            if view === ancestor { return distance }
            current = view.superview
            distance += 1
        }
        return nil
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
        if attachedScrollView !== scrollView {
            restoreAttachedScrollView()
            attachedScrollView = scrollView
        }
        update(scrollView)
    }

    private func update(_ scrollView: NSScrollView) {
        guard attachedScrollView === scrollView else { return }

        if isEnabled {
            let color = NSColor(
                srgbRed: CGFloat((glowColorHex >> 16) & 0xFF) / 255,
                green: CGFloat((glowColorHex >> 8) & 0xFF) / 255,
                blue: CGFloat(glowColorHex & 0xFF) / 255,
                alpha: 1
            )

            let scroller: GlowLaserScroller
            if let existing = scrollView.verticalScroller as? GlowLaserScroller {
                // Never mutate a custom scroller owned by another bridge instance.
                guard ownedScroller === existing else { return }
                scroller = existing
            } else {
                originalVerticalScroller = scrollView.verticalScroller
                originalScrollerStyle = scrollView.scrollerStyle
                originalHasVerticalScroller = scrollView.hasVerticalScroller
                originalAutohidesScrollers = scrollView.autohidesScrollers

                scroller = GlowLaserScroller(frame: .zero)
                ownedScroller = scroller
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
        } else {
            restoreAttachedScrollView()
        }
    }

    private func restoreAttachedScrollView() {
        guard let scrollView = attachedScrollView else {
            clearSavedScrollViewState()
            return
        }

        // A bridge may encounter a scroller replaced by another owner after
        // our attachment. Restore our scroller only if it is still installed,
        // but independently restore scroll-view flags that still match the
        // values this bridge applied.
        if let ownedScroller,
           let currentScroller = scrollView.verticalScroller,
           currentScroller === ownedScroller {
            ownedScroller.usesLaserAppearance = false
            scrollView.verticalScroller = originalVerticalScroller
        }

        restoreOwnedScrollViewProperties(scrollView)
        clearSavedScrollViewState()
    }

    private func restoreOwnedScrollViewProperties(_ scrollView: NSScrollView) {
        if scrollView.scrollerStyle == .overlay,
           let originalScrollerStyle {
            scrollView.scrollerStyle = originalScrollerStyle
        }
        if scrollView.hasVerticalScroller,
           let originalHasVerticalScroller {
            scrollView.hasVerticalScroller = originalHasVerticalScroller
        }
        if !scrollView.autohidesScrollers,
           let originalAutohidesScrollers {
            scrollView.autohidesScrollers = originalAutohidesScrollers
        }
    }

    private func clearSavedScrollViewState() {
        attachedScrollView = nil
        ownedScroller = nil
        originalVerticalScroller = nil
        originalScrollerStyle = nil
        originalHasVerticalScroller = nil
        originalAutohidesScrollers = nil
    }
}

struct GlowLaserScrollViewBridge: NSViewRepresentable {
    @Environment(\.visualStyleContext) private var visualStyle

    func makeNSView(context: Context) -> ScrollViewLaserProbeView {
        let view = ScrollViewLaserProbeView(frame: .zero)
        view.configure(
            isEnabled: visualStyle.usesEnhancedAppearance,
            glowColorHex: visualStyle.theme.glowColorHex
        )
        return view
    }

    func updateNSView(_ nsView: ScrollViewLaserProbeView, context: Context) {
        nsView.configure(
            isEnabled: visualStyle.usesEnhancedAppearance,
            glowColorHex: visualStyle.theme.glowColorHex
        )
    }
}

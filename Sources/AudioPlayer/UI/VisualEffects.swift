@preconcurrency import AppKit
import SwiftUI
import Observation

struct WindowBackgroundAppearanceBridge: NSViewRepresentable {
    let isEnhanced: Bool
    let themeHex: UInt32

    func makeNSView(context: Context) -> WindowBackgroundAppearanceView {
        let view = WindowBackgroundAppearanceView()
        view.isEnhanced = isEnhanced
        view.themeHex = themeHex
        return view
    }

    func updateNSView(_ view: WindowBackgroundAppearanceView, context: Context) {
        view.isEnhanced = isEnhanced
        view.themeHex = themeHex
        view.applyAppearance()
    }
}

@MainActor
final class WindowBackgroundAppearanceView: NSView {
    var isEnhanced = false
    var themeHex: UInt32 = 0x000000

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        applyAppearance()
    }

    func applyAppearance() {
        guard let window else { return }
        if isEnhanced {
            let red = CGFloat((themeHex >> 16) & 0xFF) / 255 * 0.12
            let green = CGFloat((themeHex >> 8) & 0xFF) / 255 * 0.12
            let blue = CGFloat(themeHex & 0xFF) / 255 * 0.12
            window.backgroundColor = NSColor(
                srgbRed: red,
                green: green,
                blue: blue,
                alpha: 1
            )
            window.titlebarAppearsTransparent = true
            window.titlebarSeparatorStyle = .none
        } else {
            window.backgroundColor = .windowBackgroundColor
            window.titlebarAppearsTransparent = false
            window.titlebarSeparatorStyle = .automatic
        }
    }
}

struct ClickSparkBurst: Identifiable, Equatable {
    let id: UUID
    let position: CGPoint
    let timestamp: Date

    init(position: CGPoint, timestamp: Date = Date()) {
        id = UUID()
        self.position = position
        self.timestamp = timestamp
    }
}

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

        init(
            onMove: @escaping (CGPoint) -> Void,
            onClick: @escaping (CGPoint) -> Void,
            onExit: @escaping () -> Void
        ) {
            self.onMove = onMove
            self.onClick = onClick
            self.onExit = onExit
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
            onMove(point)
        }

        private func handle(_ event: NSEvent) {
            guard isActive,
                  let view = captureView,
                  let window = event.window,
                  window === view.window else { return }
            let point = view.convert(event.locationInWindow, from: nil)
            guard view.bounds.contains(point) else {
                onExit()
                return
            }
            switch event.type {
            case .mouseMoved, .leftMouseDragged, .rightMouseDragged, .otherMouseDragged:
                onMove(point)
            case .leftMouseDown, .rightMouseDown, .otherMouseDown:
                onMove(point)
                onClick(point)
            default:
                break
            }
        }

        private func restoreMouseMovedEvents() {
            if let originalAcceptsMouseMovedEvents, let monitoredWindow {
                monitoredWindow.acceptsMouseMovedEvents = originalAcceptsMouseMovedEvents
            }
            originalAcceptsMouseMovedEvents = nil
            monitoredWindow = nil
        }

        func removeMonitor() {
            if let monitor { NSEvent.removeMonitor(monitor) }
            monitor = nil
            restoreMouseMovedEvents()
            isActive = false
        }
    }
}

final class PassivePointerCaptureView: NSView {
    var onWindowChange: ((NSWindow?) -> Void)?
    var onExit: (() -> Void)?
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

    override func mouseExited(with event: NSEvent) {
        onExit?()
    }

    override func hitTest(_ point: NSPoint) -> NSView? { nil }
}

struct CursorGridBackground: View {
    let location: CGPoint?
    let color: Color

    var body: some View {
        Canvas { context, size in
            guard let location,
                  size.width.isFinite, size.height.isFinite,
                  location.x.isFinite, location.y.isFinite,
                  size.width > 0, size.height > 0 else { return }
            let cell: CGFloat = 36 // 1.5× the previous 24 pt cell.
            let centerColumn = Int(location.x / cell)
            let centerRow = Int(location.y / cell)
            let maxColumn = max(0, Int(ceil(size.width / cell)))
            let maxRow = max(0, Int(ceil(size.height / cell)))
            let firstColumn = max(0, centerColumn - 4)
            let lastColumn = min(maxColumn, centerColumn + 4)
            let firstRow = max(0, centerRow - 4)
            let lastRow = min(maxRow, centerRow + 4)

            // Pointer coordinates can be outside this Canvas (the grid is reused
            // by differently sized surfaces). Never construct a closed range
            // whose lower bound exceeds its upper bound.
            guard firstColumn <= lastColumn, firstRow <= lastRow else { return }
            let columnRange = firstColumn...lastColumn
            let rowRange = firstRow...lastRow

            for row in rowRange {
                for column in columnRange {
                    let rect = CGRect(
                        x: CGFloat(column) * cell + 2,
                        y: CGFloat(row) * cell + 2,
                        width: cell - 4,
                        height: cell - 4
                    )
                    let center = CGPoint(x: rect.midX, y: rect.midY)
                    let distance = hypot(center.x - location.x, center.y - location.y)
                    let strength = max(0, 1 - distance / 154)
                    guard strength > 0.025 else { continue }
                    let square = Path(roundedRect: rect, cornerRadius: 2.5)
                    context.fill(square, with: .color(color.opacity(0.055 * strength)))
                    context.stroke(
                        square,
                        with: .color(color.opacity(0.22 * strength * strength)),
                        lineWidth: 0.7
                    )
                }
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

struct ClickSparkOverlay: View {
    let bursts: [ClickSparkBurst]

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 60.0, paused: bursts.isEmpty)) { timeline in
            Canvas { context, _ in
                let now = timeline.date
                for burst in bursts {
                    let age = now.timeIntervalSince(burst.timestamp)
                    guard age >= 0, age < 0.5 else { continue }
                    let progress = min(1, age / 0.5)
                    let eased = 1 - pow(1 - progress, 3)
                    let fadePhase = min(max((progress - 0.55) / 0.45, 0), 1)
                    let fade = 1 - fadePhase * fadePhase * (3 - 2 * fadePhase)

                    // Eight radial sparks with individually varied reach and length.
                    // This follows ClickSpark's default line burst, 360° spread,
                    // 30 pt radius and 500 ms ease-out timing.
                    for index in 0..<8 {
                        let base = Double(index) * (.pi / 4)
                        let jitter = sin(Double(index) * 17.31 + Double(burst.timestamp.timeIntervalSinceReferenceDate)) * 0.075
                        let angle = base + jitter
                        let reach = 30 * (0.82 + 0.22 * sin(Double(index) * 9.7 + 1.2)) * eased
                        let length = 14 * pow(1 - progress, 1.6)
                        let direction = CGVector(dx: cos(angle), dy: sin(angle))
                        let start = CGPoint(x: burst.position.x + direction.dx * reach,
                                            y: burst.position.y + direction.dy * reach)
                        let end = CGPoint(x: start.x + direction.dx * length,
                                          y: start.y + direction.dy * length)
                        var ray = Path()
                        ray.move(to: start)
                        ray.addLine(to: end)
                        context.drawLayer { glow in
                            glow.addFilter(.shadow(color: .white.opacity(0.42 * fade), radius: 3.5 * fade))
                            glow.stroke(ray, with: .color(.white.opacity(0.28 * fade)),
                                        style: StrokeStyle(lineWidth: 4.5 * fade, lineCap: .round))
                        }
                        context.stroke(ray, with: .color(.white.opacity(fade)),
                                       style: StrokeStyle(lineWidth: 1.8 * fade, lineCap: .round))
                    }
                    let coreRadius = 1.8 * fade
                    let core = CGRect(x: burst.position.x - coreRadius, y: burst.position.y - coreRadius,
                                      width: coreRadius * 2, height: coreRadius * 2)
                    context.fill(Path(ellipseIn: core), with: .color(.white.opacity(0.9 * fade)))
                }
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

struct SpotlightBorderBeam: ViewModifier {
    let cornerRadius: CGFloat
    let tint: Color
    let isEnabled: Bool

    @State private var pointerLocation: CGPoint?
    @State private var beamRotation: Double = 0

    private var shape: RoundedRectangle {
        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
    }

    func body(content: Content) -> some View {
        content
            .overlay {
                GeometryReader { geometry in
                    ZStack {
                        if isEnabled, let pointerLocation,
                           geometry.size.width > 0, geometry.size.height > 0 {
                            let center = UnitPoint(
                                x: min(max(pointerLocation.x / geometry.size.width, 0), 1),
                                y: min(max(pointerLocation.y / geometry.size.height, 0), 1)
                            )
                            shape.fill(
                                RadialGradient(
                                    colors: [
                                        tint.opacity(0.105),
                                        tint.opacity(0.032),
                                        .clear
                                    ],
                                    center: center,
                                    startRadius: 0,
                                    endRadius: 150
                                )
                            )
                        }

                        shape.stroke(
                            AngularGradient(
                                gradient: Gradient(stops: [
                                    .init(color: .clear, location: 0.00),
                                    .init(color: .clear, location: 0.35),
                                    .init(color: tint.opacity(0.30), location: 0.43),
                                    .init(color: .white.opacity(0.34), location: 0.48),
                                    .init(color: tint.opacity(0.26), location: 0.53),
                                    .init(color: .clear, location: 0.62),
                                    .init(color: .clear, location: 1.00)
                                ]),
                                center: .center,
                                startAngle: .degrees(beamRotation),
                                endAngle: .degrees(beamRotation + 360)
                            ),
                            lineWidth: 1.5
                        )
                        .shadow(color: tint.opacity(0.34), radius: 4)
                        .opacity(isEnabled ? 0.90 : 0)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .clipShape(shape)
                    .allowsHitTesting(false)
                }
            }
            .overlay {
                shape.stroke(Color.white.opacity(0.085), lineWidth: 0.8)
                    .allowsHitTesting(false)
            }
            .onContinuousHover { phase in
                guard isEnabled else { return }
                switch phase {
                case .active(let location):
                    pointerLocation = location
                case .ended:
                    pointerLocation = nil
                }
            }
            .onAppear {
                startBeamIfNeeded()
            }
            .onChange(of: isEnabled) { _, enabled in
                if enabled {
                    startBeamIfNeeded()
                } else {
                    pointerLocation = nil
                    beamRotation = 0
                }
            }
    }

    private func startBeamIfNeeded() {
        guard isEnabled else { return }
        beamRotation = 0
        withAnimation(.linear(duration: 11).repeatForever(autoreverses: false)) {
            beamRotation = 360
        }
    }
}

struct PixelCardSidebarButton: View {
    let title: String
    let systemImage: String
    let isSelected: Bool
    let selectedIndex: Int
    let index: Int
    let onSelect: () -> Void

    @Environment(AppController.self) private var appController
    @State private var hoverLocation: CGPoint?
    @State private var isHovered = false

    var body: some View {
        Button(action: onSelect) {
            HStack(spacing: 10) {
                Image(systemName: systemImage)
                    .font(.system(size: 15, weight: .medium))
                    .frame(width: 19)
                Text(title)
                    .modifier(EnhancedTextGlow())
                    .font(.system(size: 13, weight: isSelected ? .semibold : .medium))
                Spacer(minLength: 0)
            }
            .foregroundStyle(.white.opacity(isSelected ? 1 : 0.88))
            .padding(.horizontal, 12)
            .frame(height: 40)
            .background {
                ZStack {
                    if appController.settings.enableLiquidGlass {
                        FrostedGlassBackground()
                            .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
                    }
                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                        .fill(isSelected ? Color.white.opacity(0.14) : Color.white.opacity(isHovered ? 0.055 : 0.015))
                    if appController.isEnhancedAnimationEnabled {
                        Canvas { context, size in
                            guard let hoverLocation else { return }
                            let cell: CGFloat = 7
                            let columns = Int(ceil(size.width / cell))
                            let rows = Int(ceil(size.height / cell))
                            for row in 0..<rows {
                                for column in 0..<columns {
                                    let rect = CGRect(x: CGFloat(column) * cell + 1,
                                                      y: CGFloat(row) * cell + 1,
                                                      width: cell - 2,
                                                      height: cell - 2)
                                    let distance = hypot(rect.midX - hoverLocation.x, rect.midY - hoverLocation.y)
                                    let power = max(0, 1 - distance / 54)
                                    guard power > 0.025 else { continue }
                                    context.fill(Path(roundedRect: rect, cornerRadius: 1),
                                                 with: .color(Color.white.opacity(0.24 * power * power)))
                                }
                            }
                        }
                        .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
                    }
                }
            }
            .overlay {
                RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .strokeBorder(Color.white.opacity(isSelected ? 0.22 : (isHovered ? 0.13 : 0)), lineWidth: 0.75)
            }
            .contentShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
        }
        .buttonStyle(.plain)
        .scaleEffect(isSelected ? 1.045 : (isHovered ? 1.012 : 1))
        .offset(y: isSelected ? 0 : (index < selectedIndex ? -1.5 : (index > selectedIndex ? 1.5 : 0)))
        .animation(.spring(response: 0.42, dampingFraction: 0.62), value: isSelected)
        .onContinuousHover { phase in
            switch phase {
            case .active(let point):
                hoverLocation = point
                isHovered = true
            case .ended:
                hoverLocation = nil
                isHovered = false
            }
        }
    }
}

struct JellyRadioOption<Value: Hashable>: Identifiable {
    let value: Value
    let title: String
    var id: Value { value }
}

struct JellyRadioBar<Value: Hashable>: View {
    let options: [JellyRadioOption<Value>]
    let selection: Value
    let isEnabled: Bool
    let onSelect: (Value) -> Void

    private var selectedIndex: Int { options.firstIndex(where: { $0.value == selection }) ?? 0 }

    var body: some View {
        HStack(spacing: 7) {
            ForEach(Array(options.enumerated()), id: \.element.id) { index, option in
                Button {
                    onSelect(option.value)
                } label: {
                    Text(option.title)
                        .modifier(EnhancedTextGlow())
                        .font(.system(size: 12.5, weight: option.value == selection ? .semibold : .medium))
                        .foregroundStyle(option.value == selection ? Color.black : Color.white.opacity(0.9))
                        .lineLimit(1)
                        .frame(maxWidth: .infinity)
                        .frame(height: 30)
                        .background {
                            Capsule(style: .continuous)
                                .fill(option.value == selection ? Color.white : Color.white.opacity(0.065))
                        }
                        .overlay {
                            Capsule(style: .continuous)
                                .strokeBorder(Color.white.opacity(option.value == selection ? 0.85 : 0.10), lineWidth: 0.7)
                        }
                }
                .buttonStyle(.plain)
                .scaleEffect(option.value == selection ? 1.075 : 0.965)
                .offset(x: index < selectedIndex ? -2.5 : (index > selectedIndex ? 2.5 : 0))
                .animation(.spring(response: 0.44, dampingFraction: 0.58), value: selection)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background {
            if isEnabled {
                FrostedGlassBackground()
                    .clipShape(Capsule(style: .continuous))
            } else {
                Capsule(style: .continuous)
                    .fill(Color.white.opacity(0.035))
            }
        }
        .overlay {
            Capsule(style: .continuous)
                .strokeBorder(Color.white.opacity(0.15), lineWidth: 0.75)
        }
    }
}

struct FrostedGlassBackground: NSViewRepresentable {
    func makeNSView(context: Context) -> NSVisualEffectView {
        let view = NSVisualEffectView()
        view.material = .headerView
        view.blendingMode = .withinWindow
        view.state = .active
        return view
    }

    func updateNSView(_ view: NSVisualEffectView, context: Context) {
        view.material = .headerView
        view.blendingMode = .withinWindow
        view.state = .active
    }
}

struct RightDarkenGradientView: View {
    var body: some View {
        GeometryReader { geometry in
            LinearGradient(stops: [
                .init(color: .clear, location: 0),
                .init(color: .clear, location: 0.33),
                .init(color: .black.opacity(0.35), location: 1)
            ], startPoint: .leading, endPoint: .trailing)
            .frame(width: geometry.size.width, height: geometry.size.height)
            .blendMode(.multiply)
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

struct SpectrumBackgroundView: View {
    let displayModel: SpectrumDisplayModel
    let themeHex: UInt32
    let secondaryHex: UInt32

    @State private var spectrumOpacity = 0.0

    private var boostedTheme: Color {
        let source = Color(rgbHex: themeHex)
        let ns = NSColor(source).usingColorSpace(.deviceRGB) ?? .white
        return Color(red: min(1, ns.redComponent * 1.38),
                     green: min(1, ns.greenComponent * 1.38),
                     blue: min(1, ns.blueComponent * 1.38))
    }

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0, paused: false)) { _ in
            let levels = displayModel.levels
            Canvas { context, size in
                guard !levels.isEmpty, size.width > 0, size.height > 0 else { return }
            let count = levels.count
            let gap: CGFloat = 4
            let barWidth = max(1, (size.width - CGFloat(count - 1) * gap) / CGFloat(count))
            let base = boostedTheme
            let secondary = Color(rgbHex: secondaryHex)
            var barsPath = Path()

            for index in 0..<count {
                let level = min(max(CGFloat(levels[index]), 0), 1)
                // A gentler response curve keeps quiet passages visibly alive
                // while preserving larger excursions for stronger transients.
                let eased = pow(level, 0.76)
                let height = max(4.5, size.height * 0.58 * eased)
                let rect = CGRect(
                    x: CGFloat(index) * (barWidth + gap),
                    y: size.height - height,
                    width: barWidth,
                    height: height
                )
                barsPath.addPath(Path(roundedRect: rect, cornerRadius: min(2, barWidth * 0.25)))
            }

            // Batch all bars into one path. The previous implementation created
            // 48 independent gradient fills and 48 blend layers on every refresh.
            context.fill(
                barsPath,
                with: .linearGradient(
                    Gradient(colors: [.white.opacity(0.22), base.opacity(0.42), base.opacity(0.18)]),
                    startPoint: CGPoint(x: 0, y: 0),
                    endPoint: CGPoint(x: 0, y: size.height)
                )
            )
            context.drawLayer { layer in
                layer.blendMode = .screen
                layer.fill(
                    barsPath,
                    with: .linearGradient(
                        Gradient(colors: [secondary.opacity(0.12), secondary.opacity(0.36)]),
                        startPoint: CGPoint(x: 0, y: 0),
                        endPoint: CGPoint(x: 0, y: size.height)
                    )
                )
            }
            }
        }
        .overlay {
            LinearGradient(stops: [
                .init(color: Color(rgbHex: 0x323232), location: 0.50),
                .init(color: Color(rgbHex: 0x323232).opacity(0.55), location: 0.72),
                .init(color: Color(rgbHex: 0x323232).opacity(0), location: 1)
            ], startPoint: .bottom, endPoint: .top)
            .allowsHitTesting(false)
        }
        .mask {
            LinearGradient(stops: [
                .init(color: .clear, location: 0),
                .init(color: .white.opacity(0.72), location: 0.22),
                .init(color: .white, location: 0.78),
                .init(color: .white.opacity(0.35), location: 1)
            ], startPoint: .top, endPoint: .bottom)
        }
        .opacity(spectrumOpacity * 0.72)
        .onAppear {
            withAnimation(.easeOut(duration: 0.75)) {
                spectrumOpacity = 1
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

struct SettingsTransitionSection: Identifiable {
    let id: String
    let content: AnyView
}

struct SettingsTransitionList: View {
    let sections: [SettingsTransitionSection]
    @State private var transitionID = UUID()

    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            ListTransition<SettingsTransitionSection, AnyView>(
                items: sections,
                isInteractionEnabled: { _ in true },
                isRapidScrolling: false,
                transitionID: transitionID
            ) { section, _ in
                section.content
            }
        }
    }
}


@Observable @MainActor
final class PointerEffectsModel {
    var location: CGPoint?
    var clickBursts: [ClickSparkBurst] = []
    var isVisible = false
}

struct PointerGridLayer: View {
    let isActive: Bool
    @Bindable var model: PointerEffectsModel

    var body: some View {
        ZStack {
            GeometryReader { geometry in
                CursorGridBackground(location: model.location, color: .white)
                    .opacity(model.isVisible ? 1 : 0)
                    .frame(width: geometry.size.width, height: geometry.size.height)
            }
            .allowsHitTesting(false)

            PointerEventCaptureView(
                isActive: isActive,
                onMove: handlePointerMove,
                onClick: handlePointerClick,
                onExit: fadePointerEffects
            )
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .allowsHitTesting(false)
        }
        .animation(.easeOut(duration: 0.28), value: model.isVisible)
        .onChange(of: isActive) { _, active in
            if !active {
                fadePointerEffects()
                model.clickBursts.removeAll()
            }
        }
        .accessibilityHidden(true)
    }

    private func handlePointerMove(_ point: CGPoint) {
        guard !model.isVisible
            || (model.location.map { hypot($0.x - point.x, $0.y - point.y) >= 2.8 } ?? true) else {
            return
        }
        let start = DispatchTime.now().uptimeNanoseconds
        model.location = point
        if !model.isVisible {
            withAnimation(.easeOut(duration: 0.16)) {
                model.isVisible = true
            }
        }
        AudioDiagnosticsProbe.shared.recordPointerUpdate(durationNanoseconds: DispatchTime.now().uptimeNanoseconds - start)
    }

    private func fadePointerEffects() {
        guard model.isVisible || model.location != nil else { return }
        let fadingLocation = model.location
        withAnimation(.easeOut(duration: 0.28)) {
            model.isVisible = false
        }
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(340))
            if !model.isVisible, model.location == fadingLocation {
                model.location = nil
            }
        }
    }

    private func handlePointerClick(_ point: CGPoint) {
        let burst = ClickSparkBurst(position: point)
        model.clickBursts.append(burst)
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(520))
            model.clickBursts.removeAll { $0.id == burst.id }
        }
    }
}

struct PointerGlowLayer: View {
    @Environment(AppController.self) private var appController
    @Bindable var model: PointerEffectsModel

    var body: some View {
        GeometryReader { geometry in
            ZStack {
                if let location = model.location {
                    Circle()
                        .fill(
                            RadialGradient(
                                colors: [
                                    Color(rgbHex: appController.settings.animationSpotlightColorHex).opacity(0.19),
                                    Color(rgbHex: appController.settings.animationSpotlightColorHex).opacity(0.085),
                                    Color(rgbHex: appController.settings.animationSpotlightColorHex).opacity(0.025),
                                    .clear
                                ],
                                center: .center,
                                startRadius: 0,
                                endRadius: 148
                            )
                        )
                        .frame(width: 296, height: 296)
                        .position(x: location.x, y: location.y)
                        .opacity(model.isVisible ? 1 : 0)
                }
                ClickSparkOverlay(bursts: model.clickBursts)
            }
            .frame(width: geometry.size.width, height: geometry.size.height)
        }
        .allowsHitTesting(false)
        .animation(.easeOut(duration: 0.28), value: model.isVisible)
        .accessibilityHidden(true)
    }
}

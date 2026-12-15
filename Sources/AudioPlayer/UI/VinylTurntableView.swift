import SwiftUI
import AppKit
import Observation

@MainActor
@Observable
private final class VinylRotationState {
    static let shared = VinylRotationState()
    private(set) var angle: Double = 0
    private var lastPosition: TimeInterval?
    private var ignoreNextPositionUpdate = false

    func appear(at position: TimeInterval) {
        lastPosition = position
    }

    func update(position: TimeInterval, isActive: Bool, isPlaying: Bool) {
        let previous = lastPosition ?? position
        lastPosition = position
        guard isActive, isPlaying else { return }
        if ignoreNextPositionUpdate {
            ignoreNextPositionUpdate = false
            return
        }
        let elapsed = position - previous
        guard elapsed > 0, elapsed <= 0.25 else { return }
        angle += elapsed * 75.0
    }

    func applicationActivityChanged(isActive: Bool, position: TimeInterval) {
        lastPosition = position
        ignoreNextPositionUpdate = isActive
    }

    func playbackStateChanged(position: TimeInterval) {
        lastPosition = position
    }
}

struct VinylTurntableView: View {
    let coverImage: NSImage?
    let playbackState: Player.PlaybackState
    let playbackPosition: TimeInterval
    let isApplicationActive: Bool

    @Environment(AppController.self) private var appController
    @State private var hasAppeared = false
    private let rotationState = VinylRotationState.shared

    private var isSpinning: Bool {
        isApplicationActive && playbackState == .playing
    }

    private var tonearmAngle: Double {
        switch playbackState {
        case .playing:
            return 0
        case .paused, .stopped:
            return -38
        }
    }

    private var stateLabel: String {
        switch playbackState {
        case .playing:
            return "PLAYING"
        case .paused:
            return "PAUSED"
        case .stopped:
            return "STOPPED"
        }
    }

    var body: some View {
        ZStack {
            if appController.isEnhancedAnimationEnabled {
                RoundedRectangle(cornerRadius: 20)
                    .fill(EnhancedPalette.panel(themeHex: appController.settings.animationThemeColorHex))
            } else {
                RoundedRectangle(cornerRadius: 20)
                    .fill(
                        LinearGradient(
                            colors: [
                                Color(red: 0.19, green: 0.20, blue: 0.22),
                                Color(red: 0.08, green: 0.09, blue: 0.11)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
            }

            Circle()
                .fill(Color.black.opacity(0.32))
                .frame(
                    width: 270,
                    height: 270
                )
                .position(x: 145, y: 148)

            VinylRecordView(diameter: 250)
                .modifier(ContinuousRotationEffect(degrees: rotationState.angle))
                .animation(
                    isSpinning ? .linear(duration: 0.1) : nil,
                    value: rotationState.angle
                )
                .position(x: 145, y: 148)

            // The specular reflection belongs to a fixed light source, not the rotating record.
            VinylStaticHighlightView(diameter: 250)
                .position(x: 145, y: 148)

            // The small center label rotates with the disc and sits above the highlight,
            // leaving the SVG's outer metal ring visible around it.
            VinylCenterLabelView(coverImage: coverImage)
                .modifier(ContinuousRotationEffect(degrees: rotationState.angle))
                .animation(
                    isSpinning ? .linear(duration: 0.1) : nil,
                    value: rotationState.angle
                )
                .position(x: 145, y: 148)

            VinylTonearmView()
                .frame(width: 120, height: 160)
                // The SVG bearing center is exactly (85, 30) in its 120×160 viewBox.
                // Rotate around that point rather than the frame's top-right corner.
                .rotationEffect(
                    .degrees(tonearmAngle),
                    anchor: UnitPoint(x: 85.0 / 120.0, y: 30.0 / 160.0)
                )
                .animation(
                    isApplicationActive && hasAppeared
                        ? .easeInOut(duration: 0.30)
                        : nil,
                    value: tonearmAngle
                )
                // Keeps the bearing at deck coordinate (295, 49).
                .position(x: 270, y: 99)

            Circle()
                .fill(playbackState == .playing ? Color.green : Color.gray)
                .frame(width: 6, height: 6)
                .shadow(
                    color: appController.isEnhancedAnimationEnabled && playbackState == .playing
                        ? Color.green.opacity(0.82) : .clear,
                    radius: 7
                )
                .shadow(
                    color: appController.isEnhancedAnimationEnabled && playbackState == .playing
                        ? Color.green.opacity(0.42) : .clear,
                    radius: 13
                )
                .position(x: 330, y: 274)
        }
        .frame(width: 360, height: 300)
        .modifier(SpotlightBorderBeam(
            cornerRadius: 20,
            tint: Color(rgbHex: appController.settings.animationGlowColorHex),
            isEnabled: appController.isEnhancedAnimationEnabled
        ))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Vinyl turntable")
        .accessibilityValue(stateLabel.capitalized)
        .onAppear {
            rotationState.appear(at: playbackPosition)
            hasAppeared = true
        }
        .onChange(of: playbackPosition) { _, newPosition in
            rotationState.update(
                position: newPosition,
                isActive: isApplicationActive,
                isPlaying: playbackState == .playing
            )
        }
        .onChange(of: isApplicationActive) { _, isActive in
            rotationState.applicationActivityChanged(
                isActive: isActive,
                position: playbackPosition
            )
        }
        .onChange(of: playbackState) { _, _ in
            rotationState.playbackStateChanged(position: playbackPosition)
        }
    }
}

private enum VinylArtwork {
    static let baseDisc: NSImage? = load("vinyl-base-disc")
    static let staticHighlight: NSImage? = load("vinyl-static-highlight")

    private static func load(_ name: String) -> NSImage? {
        guard let url = Bundle.module.url(forResource: name, withExtension: "svg"),
              let image = NSImage(contentsOf: url) else {
            NSLog("Audio Player: unable to load vinyl artwork %@.svg", name)
            return nil
        }
        image.isTemplate = false
        return image
    }
}

private struct VinylRecordView: View {
    let diameter: CGFloat

    var body: some View {
        Group {
            if let image = VinylArtwork.baseDisc {
                Image(nsImage: image)
                    .resizable()
                    .interpolation(.high)
                    .shadow(color: Color(red: 0.39, green: 0.39, blue: 0.59).opacity(0.30), radius: 9)
            } else {
                fallbackDisc
            }
        }
        .frame(width: diameter, height: diameter)
        .accessibilityHidden(true)
    }

    private var fallbackDisc: some View {
        ZStack {
            Circle().fill(Color(red: 0.025, green: 0.025, blue: 0.08))
            ForEach(0..<15, id: \.self) { index in
                Circle()
                    .stroke(Color.white.opacity(index.isMultiple(of: 3) ? 0.13 : 0.055),
                            lineWidth: index.isMultiple(of: 3) ? 1.0 : 0.65)
                    .padding(10 + CGFloat(index) * 7)
            }
        }
    }
}

private struct VinylStaticHighlightView: View {
    let diameter: CGFloat

    var body: some View {
        Group {
            if let image = VinylArtwork.staticHighlight {
                Image(nsImage: image)
                    .resizable()
                    .interpolation(.high)
            }
        }
        .frame(width: diameter, height: diameter)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

private struct VinylCenterLabelView: View {
    let coverImage: NSImage?

    var body: some View {
        ZStack {
            Circle()
                .fill(Color.black.opacity(0.48))
                .frame(width: 70, height: 70)
                .blur(radius: 2)

            if let coverImage {
                Image(nsImage: coverImage)
                    .resizable()
                    .scaledToFill()
                    .frame(width: 64, height: 64)
                    .clipShape(Circle())
            } else {
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [Color(red: 0.12, green: 0.12, blue: 0.25),
                                     Color(red: 0.015, green: 0.015, blue: 0.07)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 64, height: 64)
                    .overlay {
                        GlowText("AP")
                            .font(.system(size: 12, weight: .bold, design: .rounded))
                            .tracking(1.2)
                            .foregroundStyle(.white.opacity(0.82))
                    }
            }

            Circle()
                .stroke(Color.white.opacity(0.42), lineWidth: 0.8)
                .frame(width: 64, height: 64)

            Circle()
                .fill(Color(red: 0.86, green: 0.87, blue: 0.91))
                .overlay(Circle().stroke(Color.black.opacity(0.55), lineWidth: 0.55))
                .frame(width: 3.5, height: 3.5)
        }
        .frame(width: 74, height: 74)
        .accessibilityHidden(true)
    }
}

private struct VinylTonearmView: View {
    var body: some View {
        Canvas { context, _ in
            context.drawLayer { layer in
                layer.addFilter(.shadow(color: .black.opacity(0.30), radius: 3, x: 2, y: 4))

                // Bearing housing and metal spindle.
                let bearing = Path(ellipseIn: CGRect(x: 67, y: 12, width: 36, height: 36))
                layer.fill(bearing, with: .color(Color(red: 0.20, green: 0.20, blue: 0.20)))
                layer.stroke(bearing, with: .color(Color(red: 0.40, green: 0.40, blue: 0.40)), lineWidth: 2)
                let spindle = Path(ellipseIn: CGRect(x: 75, y: 20, width: 20, height: 20))
                layer.fill(
                    spindle,
                    with: .linearGradient(
                        Gradient(colors: [Color(red: 0.62, green: 0.62, blue: 0.62), .white, Color(red: 0.46, green: 0.46, blue: 0.46)]),
                        startPoint: CGPoint(x: 75, y: 20),
                        endPoint: CGPoint(x: 95, y: 20)
                    )
                )

                let counterweight = Path(roundedRect: CGRect(x: 78, y: 8, width: 14, height: 10), cornerRadius: 2)
                layer.fill(counterweight, with: .color(Color(red: 0.26, green: 0.26, blue: 0.26)))

                var arm = Path()
                arm.move(to: CGPoint(x: 85, y: 40))
                arm.addCurve(
                    to: CGPoint(x: 65, y: 90),
                    control1: CGPoint(x: 85, y: 65),
                    control2: CGPoint(x: 75, y: 75)
                )
                arm.addLine(to: CGPoint(x: 42, y: 125))
                layer.stroke(
                    arm,
                    with: .linearGradient(
                        Gradient(colors: [Color(red: 0.62, green: 0.62, blue: 0.62), Color(red: 0.96, green: 0.96, blue: 0.96), Color(red: 0.46, green: 0.46, blue: 0.46)]),
                        startPoint: CGPoint(x: 85, y: 40),
                        endPoint: CGPoint(x: 42, y: 125)
                    ),
                    style: StrokeStyle(lineWidth: 5, lineCap: .round, lineJoin: .round)
                )

                // Headshell and stylus: local SVG coordinates translated to (42, 125), rotated 33°.
                layer.translateBy(x: 42, y: 125)
                layer.rotate(by: .degrees(33))
                let headshell = Path(roundedRect: CGRect(x: -6, y: 0, width: 12, height: 22), cornerRadius: 2)
                layer.fill(headshell, with: .color(Color(red: 0.13, green: 0.13, blue: 0.13)))
                var grip = Path()
                grip.move(to: CGPoint(x: 6, y: 8))
                grip.addLine(to: CGPoint(x: 14, y: 12))
                layer.stroke(grip, with: .color(Color(red: 0.74, green: 0.74, blue: 0.74)), style: StrokeStyle(lineWidth: 2, lineCap: .round))
                var stylus = Path()
                stylus.move(to: CGPoint(x: -2, y: 22))
                stylus.addLine(to: CGPoint(x: 2, y: 22))
                stylus.addLine(to: CGPoint(x: 0, y: 27))
                stylus.closeSubpath()
                layer.fill(stylus, with: .color(Color(red: 0.90, green: 0.22, blue: 0.21)))
            }
        }
        .frame(width: 120, height: 160)
        .accessibilityHidden(true)
    }
}

/// Animates an unwrapped scalar angle rather than SwiftUI's normalized Angle.
/// This avoids shortest-path interpolation reversing direction at 180°/360°.
private struct ContinuousRotationEffect: GeometryEffect {
    var degrees: Double

    var animatableData: Double {
        get { degrees }
        set { degrees = newValue }
    }

    func effectValue(size: CGSize) -> ProjectionTransform {
        let radians = degrees * .pi / 180.0
        let transform = CGAffineTransform(translationX: size.width / 2, y: size.height / 2)
            .rotated(by: radians)
            .translatedBy(x: -size.width / 2, y: -size.height / 2)
        return ProjectionTransform(transform)
    }
}

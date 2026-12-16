import SwiftUI
import AppKit
import Observation

struct VinylTurntableView: View {
    let coverImage: NSImage?
    let playbackState: Player.PlaybackState
    let playbackPosition: TimeInterval
    let isApplicationActive: Bool

    @Environment(\.visualStyleContext) private var visualStyle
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
            if visualStyle.usesEnhancedAppearance {
                RoundedRectangle(cornerRadius: 20)
                    .fill(EnhancedPalette.panel(themeHex: visualStyle.theme.themeColorHex))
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
                    width: 297,
                    height: 297
                )
                .position(x: 145, y: 148)

            VinylRecordView(diameter: 275)
                .modifier(ContinuousRotationEffect(degrees: rotationState.angle))
                .animation(
                    isSpinning ? .linear(duration: 0.1) : nil,
                    value: rotationState.angle
                )
                .position(x: 145, y: 148)

            // The border beam is fixed to the turntable surface; only the disc rotates.
            Circle()
                .fill(Color.clear)
                .modifier(VinylRecordBorderBeam(
                    isEnabled: visualStyle.usesEnhancedAppearance,
                    tint: Color(rgbHex: visualStyle.theme.glowColorHex)
                ))
                .frame(width: 275, height: 275)
                .position(x: 145, y: 148)

            // The specular reflection belongs to a fixed light source, not the rotating record.
            VinylStaticHighlightView(diameter: 275)
                .position(x: 145, y: 148)

            // The small center label rotates with the disc and sits above the highlight,
            // leaving the SVG's outer metal ring visible around it.
            VinylCenterLabelView(coverImage: coverImage)
                .scaleEffect(1.1)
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
                    color: visualStyle.usesEnhancedAppearance && playbackState == .playing
                        ? Color.green.opacity(1.0) : .clear,
                    radius: 7
                )
                .shadow(
                    color: visualStyle.usesEnhancedAppearance && playbackState == .playing
                        ? Color.green.opacity(0.525) : .clear,
                    radius: 13
                )
                .position(x: 330, y: 274)
        }
        .frame(width: 360, height: 300)
        .overlay {
            if !visualStyle.usesEnhancedAppearance {
                RoundedRectangle(cornerRadius: 20)
                    .stroke(Color.white.opacity(0.10), lineWidth: 1)
                    .allowsHitTesting(false)
            }
        }
        .modifier(SpotlightBorderBeam(
            cornerRadius: 20,
            tint: Color(rgbHex: visualStyle.theme.glowColorHex),
            isEnabled: visualStyle.usesEnhancedAppearance,
            showsStaticBorder: visualStyle.usesEnhancedAppearance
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

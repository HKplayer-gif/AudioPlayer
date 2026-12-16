import SwiftUI
import AppKit

struct NowPlayingArtworkHeader: View {
    let player: Player
    let playbackTimeline: PlaybackTimelineModel
    let currentTrackPresentation: CurrentTrackPresentationModel

    @Environment(AppController.self) private var appController
    @Environment(\.visualStyleContext) private var visualStyle

    var body: some View {
            HStack(alignment: .top, spacing: 18) {

                if appController.settings.playerUI == .vinyl {
                    VinylTurntableView(
                        coverImage: currentTrackPresentation.coverImage,
                        playbackState: player.playbackState,
                        playbackPosition: playbackTimeline.progress.position,
                        isApplicationActive: appController.isVisualWorkAllowed
                    )
                } else {
                    ZStack {
                        RoundedRectangle(cornerRadius: 8)
                            .fill(Color.black.opacity(0.75))

                        if let coverImage = currentTrackPresentation.coverImage {
                            Image(nsImage: coverImage)
                                .resizable()
                                .scaledToFill()
                                .clipShape(
                                    RoundedRectangle(cornerRadius: 8)
                                )
                        } else {
                            GlowText("COVER")
                                .font(.headline)
                                .foregroundStyle(.white.opacity(0.75))
                        }
                    }
                    // Classic is a player-layout choice, independent of the
                    // Native/Animation visual treatment.
                    .frame(width: 270, height: 270)
                    .clipShape(
                        RoundedRectangle(cornerRadius: 8)
                    )
                    .modifier(ClassicArtworkBorderBeam(
                        cornerRadius: 8,
                        tint: Color(rgbHex: visualStyle.theme.glowColorHex),
                        isEnabled: visualStyle.usesEnhancedAppearance
                    ))
                }

                CurrentTrackInfoView(
                    player: player,
                    track: currentTrackPresentation.track
                )
                    .padding(.top, 8)
                    .frame(maxWidth: .infinity, alignment: .leading)

                PlaybackContextView()
                    .frame(width: 220)
            }
    }
}

/// Artwork-only border treatment. Kept local to Classic artwork so changes here
/// cannot alter the turntable deck or playback-context border effects.
private struct ClassicArtworkBorderBeam: ViewModifier {
    @Environment(AppController.self) private var appController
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
                if isEnabled && appController.isVisualWorkAllowed {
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
                            .clipShape(shape)
                        }

                        // Keep the stroke and its glow outside the clipping layer.
                        // Insetting by half the stroke width keeps the full line visible.
                        shape.inset(by: 0.75)
                            .stroke(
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
                    .allowsHitTesting(false)
                    }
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
                if enabled && appController.isVisualWorkAllowed {
                    startBeamIfNeeded()
                } else {
                    pointerLocation = nil
                    beamRotation = 0
                }
            }
            .onChange(of: appController.isVisualWorkAllowed) { _, active in
                if active && isEnabled {
                    startBeamIfNeeded()
                } else {
                    pointerLocation = nil
                    beamRotation = 0
                }
            }
    }

    private func startBeamIfNeeded() {
        guard isEnabled, appController.isVisualWorkAllowed else { return }
        beamRotation = 0
        withAnimation(.linear(duration: 10).repeatForever(autoreverses: false)) {
            beamRotation = 360
        }
    }
}

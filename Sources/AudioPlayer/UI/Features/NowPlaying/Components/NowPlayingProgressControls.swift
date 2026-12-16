import SwiftUI

struct NowPlayingProgressControls: View {
    let player: Player
    let playbackTimeline: PlaybackTimelineModel
    let waveformPresentation: WaveformPresentationModel

    @Environment(AppController.self) private var appController
    @Environment(\.visualStyleContext) private var visualStyle
    @State private var beatPulseTimes: [TimeInterval] = []

    var body: some View {
        Group {
            if visualStyle.usesEnhancedAppearance {
                AudioVisualizationView(
                    analysis: waveformPresentation.analysis,
                    progress: playbackTimeline.displayPosition,
                    duration: playbackTimeline.progress.duration,
                    themeHex: visualStyle.theme.themeColorHex,
                    secondaryHex: visualStyle.theme.glowColorHex,
                    beatPulseTimes: beatPulseTimes,
                    isPlaying: player.playbackState == .playing,
                    isRenderingAllowed: appController.isVisualWorkAllowed,
                    onScrub: { position in
                        playbackTimeline.updateSeekPosition(position)
                    },
                    onSeek: { position in
                        playbackTimeline.commitSeek(at: position) {
                            appController.seek(to: $0)
                        }
                    }
                )
                .disabled(playbackTimeline.progress.duration <= 0)

                HStack(spacing: 10) {
                    GlowText("\(Int(playbackTimeline.displayPosition))s")
                        .font(.body)
                        .foregroundStyle(.primary)
                        .frame(width: 48, alignment: .leading)

                    Spacer(minLength: 8)

                    NowPlayingTransportControls(player: player, group: .primary)

                    Spacer(minLength: 8)

                    GlowText("\(Int(playbackTimeline.progress.duration))s")
                        .font(.body)
                        .foregroundStyle(.primary)
                        .frame(width: 48, alignment: .trailing)
                }
                // Keep the transport row centered; lift it slightly farther
                // than the secondary row to use the space opened by the waveform.
                .offset(y: -14)

                Spacer(minLength: 4)

                NowPlayingTransportControls(player: player, group: .secondary)
                    .offset(y: -16)
            } else {
                VStack(spacing: 8) {
                    HStack {
                        GlowText("\(Int(playbackTimeline.displayPosition))s")
                        Spacer()
                        GlowText("\(Int(playbackTimeline.progress.duration))s")
                    }
                    .font(.body)
                    .foregroundStyle(.primary)

                    WakeSlider(
                        value: Binding(
                            get: {
                                playbackTimeline.displayPosition
                            },
                            set: {
                                playbackTimeline.updateSeekPosition($0)
                            }
                        ),
                        in: 0...max(playbackTimeline.progress.duration, 0.001),
                        accessibilityLabel: "Playback position",
                        onEditingChanged: { editing in
                            if editing {
                                playbackTimeline.beginSeeking()
                            } else {
                                playbackTimeline.commitSeek {
                                    appController.seek(to: $0)
                                }
                            }
                        }
                    )
                    .disabled(playbackTimeline.progress.duration <= 0)
                }

                Spacer(minLength: 4)

                NowPlayingTransportControls(player: player, group: .primary)
                NowPlayingTransportControls(player: player, group: .secondary)
            }
        }
        .onAppear(perform: rebuildBeatPulseSchedule)
        .onChange(of: appController.bpmKeyAnalysisStatus) { _, _ in
            rebuildBeatPulseSchedule()
        }
        .onChange(of: appController.settings.screenEffectBeatRateMultiplier) { _, _ in
            rebuildBeatPulseSchedule()
        }
    }

    private func rebuildBeatPulseSchedule() {
        let beatTimes = appController.bpmKeyAnalysisResult?.beatTimes ?? []
        let multiplier = appController.settings.screenEffectBeatRateMultiplier
        beatPulseTimes =
            BeatPulseSchedule.make(
                beatTimes: beatTimes,
                multiplier: multiplier
            )

    }
}

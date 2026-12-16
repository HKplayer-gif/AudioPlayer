import SwiftUI

struct CurrentlyPlayingLayoutView: View {
    let player: Player
    let playbackTimeline: PlaybackTimelineModel
    let waveformPresentation: WaveformPresentationModel
    let currentTrackPresentation: CurrentTrackPresentationModel

    @Environment(AppController.self) private var appController
    @Environment(\.visualStyleContext) private var visualStyle

    var body: some View {

        ZStack(alignment: .top) {
            if visualStyle.usesEnhancedAppearance {
                SpectrumBackgroundView(
                    displayModel: player.spectrumDisplayModel,
                    themeHex: visualStyle.theme.themeColorHex,
                    secondaryHex: visualStyle.theme.glowColorHex,
                    isRenderingAllowed: appController.isVisualWorkAllowed
                )
                .frame(height: 540)
                .padding(.horizontal, 26)
                .offset(y: 158)
                .allowsHitTesting(false)
                .zIndex(1)

                RightDarkenGradientView()
                    .ignoresSafeArea()
                    .zIndex(2)
            }

            VStack(spacing: visualStyle.usesEnhancedAppearance ? 12 : 18) {
                NowPlayingArtworkHeader(
                    player: player,
                    playbackTimeline: playbackTimeline,
                    currentTrackPresentation: currentTrackPresentation
                )

                NowPlayingParameterControls(player: player)

                NowPlayingProgressControls(
                    player: player,
                    playbackTimeline: playbackTimeline,
                    waveformPresentation: waveformPresentation
                )
            }
            .padding(.horizontal, 30)
            .padding(.top, 30)
            .padding(.bottom, visualStyle.usesEnhancedAppearance ? 22 : 30)
            .frame(
                minWidth: 500,
                minHeight: 500
            )
            .zIndex(3)
        }

    }
}

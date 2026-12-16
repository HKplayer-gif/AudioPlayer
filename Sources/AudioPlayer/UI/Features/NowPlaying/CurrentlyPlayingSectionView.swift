import SwiftUI

struct CurrentlyPlayingSectionView: View {
    let player: Player
    let playbackTimeline: PlaybackTimelineModel
    let waveformPresentation: WaveformPresentationModel
    let currentTrackPresentation: CurrentTrackPresentationModel

    var body: some View {
        CurrentlyPlayingLayoutView(
            player: player,
            playbackTimeline: playbackTimeline,
            waveformPresentation: waveformPresentation,
            currentTrackPresentation: currentTrackPresentation
        )
    }
}

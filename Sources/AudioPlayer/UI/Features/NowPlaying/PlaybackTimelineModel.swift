import Foundation
import Observation

@MainActor
@Observable
final class PlaybackTimelineModel {
    let progress: PlaybackProgress

    private(set) var isSeeking = false
    private(set) var seekPosition: Double = 0

    init(player: Player) {
        let progress = PlaybackProgress()
        progress.update(
            position: player.currentPlaybackPosition,
            duration: player.currentTrackDuration
        )
        self.progress = progress
    }

    var displayPosition: TimeInterval {
        isSeeking ? seekPosition : progress.position
    }

    func resetForTrackChange(player: Player) {
        progress.update(
            position: player.currentPlaybackPosition,
            duration: player.currentTrackDuration,
            isPlaying: false
        )
    }

    func update(from player: Player, isApplicationActive: Bool) {

        guard !isSeeking else { return }

        let duration = player.currentTrackDuration
        let isPlaying = player.playbackState == .playing && isApplicationActive
        let playbackRate =
            player.playbackProcessingMode == .native
            ? 1.0
            : player.speed
        let position =
            player.currentPlaybackPosition(
                shouldAutoSave: false
            ) ?? progress.position

        progress.update(
            position: position,
            duration: duration,
            isPlaying: isPlaying,
            playbackRate: playbackRate
        )

    }

    func beginSeeking() {
        seekPosition = progress.position
        isSeeking = true
    }

    func updateSeekPosition(_ position: Double) {
        seekPosition = position
        isSeeking = true
    }

    func commitSeek(
        performSeek: (Double) -> Void
    ) {
        commitSeek(at: seekPosition, performSeek: performSeek)
    }

    func commitSeek(
        at position: Double,
        performSeek: (Double) -> Void
    ) {
        seekPosition = position
        performSeek(position)
        progress.update(
            position: position,
            duration: progress.duration
        )
        isSeeking = false
    }
}

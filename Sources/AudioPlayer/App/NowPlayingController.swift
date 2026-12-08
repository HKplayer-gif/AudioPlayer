import Foundation
import MediaPlayer

final class NowPlayingController {

    private let commandCenter =
        MPRemoteCommandCenter.shared()

    var onPlay: (() -> Void)?
    var onPause: (() -> Void)?
    var onTogglePlayPause: (() -> Void)?
    var onPreviousTrack: (() -> Void)?
    var onNextTrack: (() -> Void)?
    var onChangePlaybackPosition: ((TimeInterval) -> Void)?

    init() {
        configureRemoteCommands()
    }

    private func configureRemoteCommands() {
        commandCenter.playCommand.isEnabled = true
        commandCenter.pauseCommand.isEnabled = true
        commandCenter.togglePlayPauseCommand.isEnabled = true
        commandCenter.previousTrackCommand.isEnabled = true
        commandCenter.nextTrackCommand.isEnabled = true
        commandCenter.changePlaybackPositionCommand.isEnabled = false

        commandCenter.playCommand.addTarget { [weak self] _ in
            self?.onPlay?()
            return .success
        }

        commandCenter.pauseCommand.addTarget { [weak self] _ in
            self?.onPause?()
            return .success
        }

        commandCenter.togglePlayPauseCommand.addTarget { [weak self] _ in
            self?.onTogglePlayPause?()
            return .success
        }

        commandCenter.previousTrackCommand.addTarget { [weak self] _ in
            self?.onPreviousTrack?()
            return .success
        }

        commandCenter.nextTrackCommand.addTarget { [weak self] _ in
            self?.onNextTrack?()
            return .success
        }

        commandCenter.changePlaybackPositionCommand.addTarget { [weak self] event in
            guard let self,
                  let positionEvent = event as? MPChangePlaybackPositionCommandEvent,
                  positionEvent.positionTime.isFinite else {
                return .commandFailed
            }

            self.onChangePlaybackPosition?(positionEvent.positionTime)
            return .success
        }
    }

    func update(
        playbackState: Player.PlaybackState,
        currentTrackURL: URL?,
        currentTrackDuration: TimeInterval,
        playbackPosition: TimeInterval,
        playbackRate: Double
    ) {
        let infoCenter = MPNowPlayingInfoCenter.default()
        let duration = max(0.0, currentTrackDuration)

        commandCenter.changePlaybackPositionCommand.isEnabled =
            currentTrackURL != nil && duration > 0

        guard let currentTrackURL else {
            infoCenter.nowPlayingInfo = nil
            infoCenter.playbackState = .stopped
            return
        }

        let title = currentTrackURL
            .deletingPathExtension()
            .lastPathComponent

        let elapsedTime = min(max(playbackPosition, 0.0), duration)
        let safePlaybackRate = playbackRate.isFinite
            ? max(0.0, playbackRate)
            : 0.0

        infoCenter.nowPlayingInfo = [
            MPMediaItemPropertyTitle: title,
            MPMediaItemPropertyPlaybackDuration: duration,
            MPNowPlayingInfoPropertyElapsedPlaybackTime: elapsedTime,
            MPNowPlayingInfoPropertyPlaybackRate: safePlaybackRate,
            MPNowPlayingInfoPropertyDefaultPlaybackRate: 1.0
        ]

        switch playbackState {
        case .playing:
            infoCenter.playbackState = .playing

        case .paused:
            infoCenter.playbackState = .paused

        case .stopped:
            infoCenter.playbackState = .stopped
        }
    }
}

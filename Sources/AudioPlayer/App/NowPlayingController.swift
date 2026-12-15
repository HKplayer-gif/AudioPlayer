import Foundation
import MediaPlayer

final class NowPlayingController {

    private let commandCenter =
        MPRemoteCommandCenter.shared()
    private var lastLoggedCommandState: String?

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
        commandCenter.playCommand.isEnabled = false
        commandCenter.pauseCommand.isEnabled = false
        commandCenter.togglePlayPauseCommand.isEnabled = false
        commandCenter.previousTrackCommand.isEnabled = false
        commandCenter.nextTrackCommand.isEnabled = false
        commandCenter.changePlaybackPositionCommand.isEnabled = false

        commandCenter.playCommand.addTarget { [weak self] _ in
            NSLog("AudioPlayer Now Playing: system play command received.")
            self?.onPlay?()
            return .success
        }

        commandCenter.pauseCommand.addTarget { [weak self] _ in
            NSLog("AudioPlayer Now Playing: system pause command received.")
            self?.onPause?()
            return .success
        }

        commandCenter.togglePlayPauseCommand.addTarget { [weak self] _ in
            NSLog("AudioPlayer Now Playing: system toggle-play-pause command received.")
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
        playbackRate: Double,
        playbackControlEnabled: Bool,
        trackNavigationEnabled: Bool
    ) {
        let infoCenter = MPNowPlayingInfoCenter.default()
        let duration = max(0.0, currentTrackDuration)

        let hasTrack = currentTrackURL != nil
        let commandState = "track=\(hasTrack), playback=\(playbackState), controls=\(playbackControlEnabled), navigation=\(trackNavigationEnabled)"
        if commandState != lastLoggedCommandState {
            lastLoggedCommandState = commandState
            NSLog("AudioPlayer Now Playing: %@.", commandState)
        }
        commandCenter.playCommand.isEnabled = hasTrack && playbackControlEnabled
        commandCenter.pauseCommand.isEnabled = hasTrack && playbackControlEnabled
        commandCenter.togglePlayPauseCommand.isEnabled = hasTrack && playbackControlEnabled
        commandCenter.previousTrackCommand.isEnabled = hasTrack && trackNavigationEnabled
        commandCenter.nextTrackCommand.isEnabled = hasTrack && trackNavigationEnabled
        commandCenter.changePlaybackPositionCommand.isEnabled = hasTrack && duration > 0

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
            // A restored track is loaded and waiting at its saved position.
            // Publish it as paused (not an empty/stopped session) so macOS can
            // route the first hardware Play/Pause media key back to this app.
            infoCenter.playbackState = .paused
        }
    }
}

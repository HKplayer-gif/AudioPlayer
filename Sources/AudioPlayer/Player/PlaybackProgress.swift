import Foundation
import Observation

@Observable
final class PlaybackProgress {
    private var anchorPosition: TimeInterval = 0
    private var anchorDate = Date()
    private var isPlaying = false
    private var playbackRate: Double = 1

    private(set) var duration: TimeInterval = 0

    /// Interpolates between audio-engine position samples so the UI remains
    /// fluid when AVAudioPlayerNode temporarily has no render timestamp.
    var position: TimeInterval {
        let elapsed = isPlaying ? max(0, Date().timeIntervalSince(anchorDate)) : 0
        return min(max(anchorPosition + elapsed * playbackRate, 0), duration)
    }

    func update(
        position: TimeInterval,
        duration: TimeInterval,
        isPlaying: Bool = false,
        playbackRate: Double = 1
    ) {
        let now = Date()
        let nextDuration = max(0, duration)
        let incoming = min(max(position.isFinite ? position : anchorPosition, 0), nextDuration)
        let predicted = min(max(self.position, 0), nextDuration)

        // While playing, never let a stale engine sample pull the visible
        // position backwards. Explicit seeks call update with isPlaying=false.
        let nextPosition = isPlaying ? max(incoming, predicted) : incoming
        self.duration = nextDuration
        anchorPosition = min(nextPosition, nextDuration)
        anchorDate = now
        self.isPlaying = isPlaying
        self.playbackRate = playbackRate.isFinite ? min(max(playbackRate, 0.1), 3.0) : 1
    }

    func preserveCurrentPosition() {
        update(position: position, duration: duration, isPlaying: false)
    }

    func reset() {
        duration = 0
        anchorPosition = 0
        anchorDate = Date()
        isPlaying = false
        playbackRate = 1
    }

    var displayPosition: Int {
        max(0, Int(position))
    }
}

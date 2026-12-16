import Foundation
import Observation

@MainActor
@Observable
final class VinylRotationState {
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

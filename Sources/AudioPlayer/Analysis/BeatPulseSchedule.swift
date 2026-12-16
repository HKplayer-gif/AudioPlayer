import Foundation

enum BeatPulseSchedule {
    static let minimumInterval: TimeInterval = 1.01

    static func make(
        beatTimes: [TimeInterval],
        multiplier: Double,
        minimumInterval: TimeInterval = minimumInterval
    ) -> [TimeInterval] {
        let base = interpolatedTimes(beatTimes: beatTimes, multiplier: multiplier)
        guard !hasRequiredSpacing(base, minimumInterval: minimumInterval) else {
            return base
        }

        for divisor in [2.0, 4.0, 8.0] {
            let reduced = interpolatedTimes(
                beatTimes: beatTimes,
                multiplier: multiplier / divisor
            )
            if hasRequiredSpacing(reduced, minimumInterval: minimumInterval) {
                return reduced
            }
        }

        // If even the eighth-rate schedule cannot satisfy the interval (for
        // example, malformed or unusually dense beat data), retain the user's
        // selected rhythm rather than silently inventing another cadence.
        return base
    }

    private static func interpolatedTimes(
        beatTimes: [TimeInterval],
        multiplier: Double
    ) -> [TimeInterval] {
        let beats = beatTimes.filter { $0.isFinite }.sorted()
        guard !beats.isEmpty, multiplier.isFinite, multiplier > 0 else { return [] }
        guard beats.count > 1 else { return beats }

        let safeMultiplier = min(max(multiplier, 0.0001), 4.0)
        let lastBeatPosition = Double(beats.count - 1)
        let lastEventIndex = Int(floor(lastBeatPosition * safeMultiplier + 1e-9))
        return (0...lastEventIndex).compactMap { index in
            let beatPosition = Double(index) / safeMultiplier
            let lower = Int(floor(beatPosition))
            let fraction = beatPosition - Double(lower)
            guard lower < beats.count else { return nil }
            guard lower + 1 < beats.count else { return beats[lower] }
            return beats[lower] + (beats[lower + 1] - beats[lower]) * fraction
        }
    }

    private static func hasRequiredSpacing(
        _ times: [TimeInterval],
        minimumInterval: TimeInterval
    ) -> Bool {
        guard times.count > 1 else { return true }
        return zip(times, times.dropFirst()).allSatisfy {
            $1 - $0 > minimumInterval
        }
    }
}

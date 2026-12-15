import AVFAudio
import Foundation

struct WaveformBucket: Sendable {
    let minimum: Float
    let maximum: Float
}

struct WaveformAnalysis: Sendable {
    let identity = UUID()
    let sampleRate: Double
    let duration: TimeInterval
    let levels: [[WaveformBucket]]

    func level(forPixelWidth width: CGFloat) -> [WaveformBucket] {
        guard !levels.isEmpty else { return [] }
        let targetCount = max(1, Int(width * 2.0))
        return levels.first(where: { $0.count <= targetCount }) ?? levels.last ?? []
    }
}

enum WaveformAnalyzer {
    static let samplesPerBucket = 32
    private static let readFrameCount: AVAudioFrameCount = 8192

    static func analyze(url: URL) throws -> WaveformAnalysis {
        let file = try AVAudioFile(
            forReading: url,
            commonFormat: .pcmFormatFloat32,
            interleaved: false
        )
        let format = file.processingFormat
        let sampleRate = format.sampleRate
        let channelCount = Int(format.channelCount)
        guard sampleRate > 0, channelCount > 0 else {
            throw WaveformAnalysisError.invalidAudioFormat
        }

        guard let buffer = AVAudioPCMBuffer(
            pcmFormat: format,
            frameCapacity: readFrameCount
        ), let channels = buffer.floatChannelData else {
            throw WaveformAnalysisError.floatPCMUnavailable
        }

        var baseLevel: [WaveformBucket] = []
        baseLevel.reserveCapacity(
            Int(ceil(Double(file.length) / Double(samplesPerBucket)))
        )

        var bucketMinimum = Float.greatestFiniteMagnitude
        var bucketMaximum = -Float.greatestFiniteMagnitude
        var bucketFrameCount = 0
        var bucketHasFiniteSample = false

        while file.framePosition < file.length {
            try Task.checkCancellation()
            try file.read(into: buffer, frameCount: readFrameCount)
            let frameCount = Int(buffer.frameLength)
            guard frameCount > 0 else { break }

            for frame in 0..<frameCount {
                for channel in 0..<channelCount {
                    let sample = channels[channel][frame]
                    guard sample.isFinite else { continue }
                    bucketMinimum = min(bucketMinimum, sample)
                    bucketMaximum = max(bucketMaximum, sample)
                    bucketHasFiniteSample = true
                }

                bucketFrameCount += 1
                if bucketFrameCount == samplesPerBucket {
                    baseLevel.append(
                        WaveformBucket(
                            minimum: bucketHasFiniteSample ? bucketMinimum : 0,
                            maximum: bucketHasFiniteSample ? bucketMaximum : 0
                        )
                    )
                    bucketMinimum = Float.greatestFiniteMagnitude
                    bucketMaximum = -Float.greatestFiniteMagnitude
                    bucketFrameCount = 0
                    bucketHasFiniteSample = false
                }
            }
        }

        if bucketFrameCount > 0 {
            baseLevel.append(
                WaveformBucket(
                    minimum: bucketHasFiniteSample ? bucketMinimum : 0,
                    maximum: bucketHasFiniteSample ? bucketMaximum : 0
                )
            )
        }

        var levels: [[WaveformBucket]] = []
        if !baseLevel.isEmpty {
            levels.append(baseLevel)
            while let previous = levels.last, previous.count > 1 {
                var next: [WaveformBucket] = []
                next.reserveCapacity((previous.count + 1) / 2)
                var index = 0
                while index < previous.count {
                    let first = previous[index]
                    if index + 1 < previous.count {
                        let second = previous[index + 1]
                        next.append(
                            WaveformBucket(
                                minimum: min(first.minimum, second.minimum),
                                maximum: max(first.maximum, second.maximum)
                            )
                        )
                    } else {
                        next.append(first)
                    }
                    index += 2
                }
                levels.append(next)
            }
        }

        let duration = Double(file.length) / sampleRate
        return WaveformAnalysis(
            sampleRate: sampleRate,
            duration: duration,
            levels: levels
        )
    }
}

enum WaveformAnalysisError: Error {
    case invalidAudioFormat
    case floatPCMUnavailable
}


@MainActor
final class WaveformAnalysisCache {
    static let shared = WaveformAnalysisCache()

    private var values: [URL: WaveformAnalysis] = [:]
    private var recency: [URL] = []
    private let capacity = 2

    func value(for url: URL) -> WaveformAnalysis? {
        let key = url.standardizedFileURL
        guard let value = values[key] else { return nil }
        recency.removeAll { $0 == key }
        recency.append(key)
        return value
    }

    func insert(_ value: WaveformAnalysis, for url: URL) {
        let key = url.standardizedFileURL
        values[key] = value
        recency.removeAll { $0 == key }
        recency.append(key)
        while recency.count > capacity {
            let expired = recency.removeFirst()
            values.removeValue(forKey: expired)
        }
    }
}

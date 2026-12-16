import Accelerate
import AVFAudio
import AudioAnalysisBridge
import Foundation
import Observation

private let spectrumUpdateInterval: TimeInterval = 0.050

@Observable
final class SpectrumDisplayModel {
    private(set) var levels: [Float] = Array(repeating: 0, count: 48)
    private(set) var previousLevels: [Float] = Array(repeating: 0, count: 48)
    private(set) var lastUpdateDate = Date()

    func update(_ newLevels: [Float]) {

        guard newLevels != levels else { return }
        previousLevels = levels
        levels = newLevels
        lastUpdateDate = Date()

    }

    func interpolatedLevels(at date: Date) -> [Float] {

        let fraction = Float(
            min(max(date.timeIntervalSince(lastUpdateDate) / spectrumUpdateInterval, 0), 1))
        return zip(previousLevels, levels).map { previous, current in
            previous + (current - previous) * fraction
        }

    }

    func reset() {
        let silence = Array(repeating: Float.zero, count: 48)
        previousLevels = silence
        levels = silence
        lastUpdateDate = Date()
    }
}


final class SpectrumMonitor: @unchecked Sendable {
    private static let fftSize = 4096
    private static let log2FFTSize = vDSP_Length(12)
    private static let bandCount = 48
    private static let ringCapacity: UInt32 = 32768
    private static let analysisInterval = spectrumUpdateInterval
    private static let attackTimeConstant: TimeInterval = 0.065
    private static let releaseTimeConstant: TimeInterval = 0.210

    var onLevelsChanged: (([Float]) -> Void)?

    private let ring: OpaquePointer?
    private let queue = DispatchQueue(label: "com.audioplayer.spectrum-analysis", qos: .utility)
    private var timer: DispatchSourceTimer?
    private var isActive = false
    private var isPlaying = false
    private var windowSamples = [Float](repeating: 0, count: fftSize)
    private var inputSamples = [Float](repeating: 0, count: fftSize)
    private var real = [Float](repeating: 0, count: fftSize)
    private var imaginary = [Float](repeating: 0, count: fftSize)
    private var magnitudes = [Float](repeating: 0, count: fftSize / 2)
    private var hannWindow = [Float](repeating: 0, count: fftSize)
    private var targetLevels = [Float](repeating: 0, count: bandCount)
    private var smoothedLevels = [Float](repeating: 0, count: bandCount)
    private var windowWriteIndex = 0
    private var windowSampleCount = 0
    private var noInputTicks = 0
    private var fftSetup: FFTSetup?
    private var lastPublishedLevels = [Float](repeating: -1, count: bandCount)

    init() {
        ring = ap_audio_sample_ring_create(Self.ringCapacity)
        fftSetup = vDSP_create_fftsetup(Self.log2FFTSize, FFTRadix(kFFTRadix2))
        hannWindow.withUnsafeMutableBufferPointer { pointer in
            if let base = pointer.baseAddress {
                vDSP_hann_window(base, vDSP_Length(Self.fftSize), Int32(vDSP_HANN_NORM))
            }
        }
    }

    deinit {
        shutdown()
        if let fftSetup {
            vDSP_destroy_fftsetup(fftSetup)
        }
        if let ring {
            ap_audio_sample_ring_destroy(ring)
        }
    }

    func append(_ buffer: AVAudioPCMBuffer) {
        guard let ring else { return }
        let channels = buffer.floatChannelData
        let left = channels?[0]
        let right = (buffer.format.channelCount > 1) ? channels?[1] : nil
        ap_audio_sample_ring_push(
            ring,
            left,
            right,
            buffer.frameLength,
            buffer.format.sampleRate
        )
    }


    func setState(active: Bool, playing: Bool) {
        queue.async { [weak self] in
            guard let self else { return }
            let previousActive = self.isActive
            let previousPlaying = self.isPlaying
            guard previousActive != active || previousPlaying != playing else { return }
            self.isActive = active
            self.isPlaying = playing
            self.synchronizeProcessingState(
                previousActive: previousActive,
                previousPlaying: previousPlaying
            )
        }
    }

    func setPlaying(_ playing: Bool) {
        queue.async { [weak self] in
            guard let self, self.isPlaying != playing else { return }
            let previousActive = self.isActive
            let previousPlaying = self.isPlaying
            self.isPlaying = playing
            self.synchronizeProcessingState(
                previousActive: previousActive,
                previousPlaying: previousPlaying
            )
        }
    }

    private func synchronizeProcessingState(
        previousActive: Bool,
        previousPlaying: Bool
    ) {
        guard isActive else {
            if let ring {
                ap_audio_sample_ring_set_enabled(ring, 0)
                ap_audio_sample_ring_discard(ring)
            }
            stopTimer()
            resetAnalysisBuffers()
            publishSilence()
            return
        }

        let shouldCaptureAudio = isPlaying
        if let ring {
            ap_audio_sample_ring_set_enabled(ring, shouldCaptureAudio ? 1 : 0)
            if shouldCaptureAudio != previousPlaying || !previousActive {
                ap_audio_sample_ring_discard(ring)
            }
        }

        if shouldCaptureAudio {
            if !previousActive || !previousPlaying {
                resetAnalysisBuffers()
                lastPublishedLevels = Array(repeating: -1, count: Self.bandCount)
            }
            startTimer()
        } else {
            if previousPlaying {
                windowWriteIndex = 0
                windowSampleCount = 0
                noInputTicks = 0
                targetLevels = Array(repeating: 0, count: Self.bandCount)
            }
            if smoothedLevels.contains(where: { $0 > 0.001 }) {
                startTimer()
            } else {
                stopTimer()
                resetAnalysisBuffers()
                publishSilence()
            }
        }
    }

    private func resetAnalysisBuffers() {
        windowWriteIndex = 0
        windowSampleCount = 0
        noInputTicks = 0
        targetLevels = Array(repeating: 0, count: Self.bandCount)
        smoothedLevels = Array(repeating: 0, count: Self.bandCount)
    }

    private func publishSilence() {
        let silence = Array(repeating: Float.zero, count: Self.bandCount)
        lastPublishedLevels = silence
        DispatchQueue.main.async { [weak self] in
            self?.onLevelsChanged?(silence)
        }
    }

    func shutdown() {
        queue.sync {
            stopTimer()
            isActive = false
            isPlaying = false
            if let ring {
                ap_audio_sample_ring_set_enabled(ring, 0)
                ap_audio_sample_ring_discard(ring)
            }
        }
    }

    private func startTimer() {
        guard timer == nil else { return }
        let source = DispatchSource.makeTimerSource(queue: queue)
        let intervalMilliseconds = Int(Self.analysisInterval * 1_000)
        source.schedule(
            deadline: .now() + .milliseconds(intervalMilliseconds),
            repeating: .milliseconds(intervalMilliseconds),
            leeway: .milliseconds(8)
        )
        source.setEventHandler { [weak self] in
            self?.processFrame()
        }
        timer = source
        source.resume()
    }

    private func stopTimer() {
        timer?.setEventHandler {}
        timer?.cancel()
        timer = nil
    }

    private func processFrame() {

        guard isActive else {
            stopTimer()
            return
        }

        if isPlaying {
            var receivedSamples = 0
            if let ring {
                receivedSamples = inputSamples.withUnsafeMutableBufferPointer { pointer in
                    guard let base = pointer.baseAddress else { return 0 }
                    return Int(
                        ap_audio_sample_ring_read_latest(
                            ring,
                            base,
                            UInt32(pointer.count)
                        ))
                }
            }

            if receivedSamples > 0 {
                noInputTicks = 0
                for index in 0..<receivedSamples {
                    windowSamples[windowWriteIndex] = inputSamples[index]
                    windowWriteIndex = (windowWriteIndex + 1) % Self.fftSize
                    windowSampleCount = min(windowSampleCount + 1, Self.fftSize)
                }
                if windowSampleCount == Self.fftSize {
                    analyzeWindow()
                }
            } else {
                noInputTicks += 1
                if noInputTicks >= 4 {
                    targetLevels = Array(repeating: 0, count: Self.bandCount)
                }
            }
        } else {
            // Playback is paused: release the last visible levels without reading
            // the audio ring or executing another FFT.
            targetLevels = Array(repeating: 0, count: Self.bandCount)
        }

        let attack = Float(1.0 - exp(-Self.analysisInterval / Self.attackTimeConstant))
        let release = Float(1.0 - exp(-Self.analysisInterval / Self.releaseTimeConstant))
        for index in 0..<Self.bandCount {
            let target = targetLevels[index]
            let current = smoothedLevels[index]
            let coefficient = target > current ? attack : release
            let next = current + (target - current) * coefficient
            smoothedLevels[index] = min(max(next, 0), 1)
        }

        if !isPlaying && smoothedLevels.allSatisfy({ $0 <= 0.001 }) {
            let shouldPublish = lastPublishedLevels.contains(where: { $0 > 0 })
            smoothedLevels = Array(repeating: 0, count: Self.bandCount)
            lastPublishedLevels = Array(repeating: 0, count: Self.bandCount)
            stopTimer()
            if shouldPublish {
                publishSilence()
            }
            return
        }

        let snapshot = smoothedLevels
        let shouldPublish = zip(snapshot, lastPublishedLevels).contains {
            abs($0 - $1) > 0.001
        }
        guard shouldPublish else { return }
        lastPublishedLevels = snapshot
        DispatchQueue.main.async { [weak self] in
            self?.onLevelsChanged?(snapshot)
        }

    }

    private func analyzeWindow() {
        guard let fftSetup else { return }

        var mean: Float = 0
        for sample in windowSamples {
            mean += sample
        }
        mean /= Float(Self.fftSize)

        for index in 0..<Self.fftSize {
            let sourceIndex = (windowWriteIndex + index) % Self.fftSize
            real[index] = (windowSamples[sourceIndex] - mean) * hannWindow[index]
            imaginary[index] = 0
        }

        real.withUnsafeMutableBufferPointer { realPointer in
            imaginary.withUnsafeMutableBufferPointer { imaginaryPointer in
                guard let realBase = realPointer.baseAddress,
                      let imaginaryBase = imaginaryPointer.baseAddress else { return }
                var split = DSPSplitComplex(realp: realBase, imagp: imaginaryBase)
                vDSP_fft_zip(fftSetup, &split, 1, Self.log2FFTSize, FFTDirection(FFT_FORWARD))
                magnitudes.withUnsafeMutableBufferPointer { magnitudePointer in
                    if let magnitudeBase = magnitudePointer.baseAddress {
                        vDSP_zvmags(&split, 1, magnitudeBase, 1, vDSP_Length(Self.fftSize / 2))
                    }
                }
            }
        }

        let sampleRate = ap_audio_sample_ring_sample_rate(ring) > 0
            ? ap_audio_sample_ring_sample_rate(ring)
            : 44_100.0
        let minimumFrequency = 35.0
        let maximumFrequency = min(18_000.0, sampleRate * 0.48)
        let normalization = Float(Self.fftSize * Self.fftSize)

        for band in 0..<Self.bandCount {
            let lowerFraction = Double(band) / Double(Self.bandCount)
            let upperFraction = Double(band + 1) / Double(Self.bandCount)
            let lowerFrequency = minimumFrequency * pow(maximumFrequency / minimumFrequency, lowerFraction)
            let upperFrequency = minimumFrequency * pow(maximumFrequency / minimumFrequency, upperFraction)
            let lowerBin = max(1, Int(lowerFrequency * Double(Self.fftSize) / sampleRate))
            let upperBin = min(Self.fftSize / 2, max(lowerBin + 1, Int(upperFrequency * Double(Self.fftSize) / sampleRate)))

            var peakPower: Float = 0
            if lowerBin < upperBin {
                for bin in lowerBin..<upperBin {
                    peakPower = max(peakPower, magnitudes[bin] / normalization)
                }
            }

            let decibels = 10 * log10(max(peakPower, 1.0e-9))
            targetLevels[band] = min(max((decibels + 78) / 78, 0), 1)
        }
    }
}

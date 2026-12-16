import Foundation
import Observation

@MainActor
@Observable
final class WaveformPresentationModel {
    private(set) var analysis: WaveformAnalysis?
    private var currentURL: URL?
    private var analysisTask: Task<WaveformAnalysis, Error>?
    private var analysisRequestID: UUID?

    func load(url: URL?, isEnabled: Bool) async {
        cancelAnalysis()

        guard let url else {
            currentURL = nil
            analysis = nil
            return
        }

        if currentURL != url {
            cancelAnalysis()
            currentURL = url
            analysis = nil
        }

        guard isEnabled else {
            cancelAnalysis()
            return
        }

        if let cached = WaveformAnalysisCache.shared.value(for: url) {
            guard !Task.isCancelled, currentURL == url else { return }
            analysis = cached
            return
        }

        let requestID = UUID()
        let task = Task.detached(priority: .utility) {
            let result = try WaveformAnalyzer.analyze(url: url)
            try Task.checkCancellation()
            await WaveformAnalysisCache.shared.insert(result, for: url)
            return result
        }
        analysisTask = task
        analysisRequestID = requestID

        do {
            let result = try await withTaskCancellationHandler {
                try await task.value
            } onCancel: {
                task.cancel()
            }

            guard !Task.isCancelled,
                  currentURL == url,
                  analysisRequestID == requestID else { return }
            analysis = result
            analysisTask = nil
            analysisRequestID = nil
        } catch is CancellationError {
            if analysisRequestID == requestID {
                analysisTask = nil
                analysisRequestID = nil
            }
        } catch {
            if analysisRequestID == requestID {
                analysisTask = nil
                analysisRequestID = nil
            }
            NSLog(
                "Audio Player waveform analysis failed: %@",
                String(describing: error)
            )
        }
    }

    func cancelAnalysis() {
        analysisTask?.cancel()
        analysisTask = nil
        analysisRequestID = nil
    }
}

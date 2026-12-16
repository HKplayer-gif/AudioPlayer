import AppKit
import Foundation

enum DroppedURLLoader {
    private final class ResultBox: @unchecked Sendable {
        private let lock = NSLock()
        private var urlsByIndex: [Int: URL] = [:]

        func insert(_ url: URL, at index: Int) {
            lock.lock()
            defer { lock.unlock() }
            urlsByIndex[index] = url
        }

        func collectedURLs() -> [URL] {
            lock.lock()
            defer { lock.unlock() }
            return urlsByIndex.keys.sorted().compactMap { urlsByIndex[$0] }
        }
    }

    @MainActor
    static func load(from providers: [NSItemProvider]) async -> [URL] {
        let results = ResultBox()

        return await withCheckedContinuation { continuation in
            let group = DispatchGroup()

            for (index, provider) in providers.enumerated() {
                group.enter()

                _ = provider.loadObject(ofClass: URL.self) { url, _ in
                    if let url {
                        results.insert(url, at: index)
                    }

                    group.leave()
                }
            }

            group.notify(queue: .main) {
                continuation.resume(returning: results.collectedURLs())
            }
        }
    }
}

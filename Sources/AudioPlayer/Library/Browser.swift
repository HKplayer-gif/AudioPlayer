import Foundation
import Observation

@MainActor
@Observable
final class Browser {
    private let stateStore: StateStore
    private let stateFileName = "browser.json"

    private(set) var track: Track?
    private(set) var fileURL: URL?
    private(set) var availability: FileAvailability = .temporarilyUnavailable

    init(stateStore: StateStore = StateStore()) {
        self.stateStore = stateStore
        Task { @MainActor in await restore() }
    }

    func select(_ url: URL) async -> Bool {
        guard FileAvailability.check(url) == .available,
              let scannedTrack = await LibraryScanner.scanFile(fileURL: url) else {
            return false
        }

        do {
            try stateStore.save(scannedTrack.filePath, to: stateFileName)
        } catch {
            return false
        }
        fileURL = scannedTrack.filePath
        track = scannedTrack
        availability = .available
        return true
    }

    func clear() {
        guard fileURL != nil || track != nil else { return }
        do {
            try stateStore.remove(stateFileName)
        } catch {
            return
        }
        fileURL = nil
        track = nil
        availability = .temporarilyUnavailable
    }

    func refresh() async {
        guard let savedURL = fileURL ?? stateStore.load(URL.self, from: stateFileName) else {
            track = nil
            fileURL = nil
            return
        }
        await restoreTrack(for: savedURL)
    }

    private func restore() async {
        guard let savedURL = stateStore.load(URL.self, from: stateFileName) else {
            track = nil
            fileURL = nil
            return
        }
        fileURL = savedURL.standardizedFileURL
        await restoreTrack(for: savedURL)
    }

    private func restoreTrack(for url: URL) async {
        fileURL = url.standardizedFileURL
        availability = FileAvailability.check(url)

        guard availability == .available else {
            track = nil
            return
        }

        guard let scannedTrack = await LibraryScanner.scanFile(fileURL: url) else {
            // A metadata/decoder/read failure is not proof that the path vanished.
            availability = .temporarilyUnavailable
            track = nil
            return
        }

        track = scannedTrack
        availability = .available
    }
}

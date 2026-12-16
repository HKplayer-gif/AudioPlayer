import Foundation
import Observation

@MainActor
@Observable
final class Library {

    enum SortOrder {
        case nameAscending
        case nameDescending
    }

    private(set) var tracks: [Track] = []
    private var refreshGeneration: UInt64 = 0

    var sortOrder: SortOrder = .nameAscending

    var sortedTracks: [Track] {
        switch sortOrder {
        case .nameAscending:
            return tracks.sorted {
                $0.title.localizedCaseInsensitiveCompare($1.title)
                    == .orderedAscending
            }

        case .nameDescending:
            return tracks.sorted {
                $0.title.localizedCaseInsensitiveCompare($1.title)
                    == .orderedDescending
            }
        }
    }

    func remove(_ url: URL) {
        let normalizedURL = url.standardizedFileURL
        tracks.removeAll {
            $0.filePath.standardizedFileURL == normalizedURL
        }
    }


    func clear() {
        refreshGeneration &+= 1
        tracks.removeAll()
    }

    @discardableResult
    func refresh(from folderURL: URL) async -> Bool {
        refreshGeneration &+= 1
        let generation = refreshGeneration

        do {
            let scannedTracks = try await LibraryScanner.scan(folderURL: folderURL)
            guard generation == refreshGeneration else {
                return false
            }
            tracks = scannedTracks
            applySorting()
            return true
        } catch {
            // A failed enumeration is not an empty library. Keep the last valid result.
            return false
        }
    }

    private func applySorting() {
        tracks.sort { lhs, rhs in
            let result = lhs.title.localizedCaseInsensitiveCompare(rhs.title)

            switch sortOrder {
            case .nameAscending:
                return result == .orderedAscending

            case .nameDescending:
                return result == .orderedDescending
            }
        }
    }
}

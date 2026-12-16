import Foundation
import Observation

@Observable
final class SelectedFolder {
    private let stateStore: StateStore
    private let stateFileName = "selected-folder.json"

    let history: SelectedFolderHistory

    private(set) var folderURL: URL?
    private(set) var folderWasNotFound = false
    private(set) var folderTemporarilyUnavailable = false
    private(set) var folderMissingPromptAcknowledged = false

    init(
        stateStore: StateStore = StateStore(),
        history: SelectedFolderHistory? = nil
    ) {
        self.stateStore = stateStore
        self.history = history ?? SelectedFolderHistory(stateStore: stateStore)
        restore()
    }

    var folderName: String {
        folderURL?.lastPathComponent ?? "No Folder Selected"
    }

    var hasFolder: Bool { folderURL != nil }

    func select(_ url: URL) throws {
        let availability = FileAvailability.check(url)
        guard availability == .available else {
            throw availability == .temporarilyUnavailable
                ? SelectedFolderError.temporarilyUnavailable
                : SelectedFolderError.invalidFolder
        }
        guard let isDirectory = FileAvailability.isDirectory(url) else {
            throw SelectedFolderError.temporarilyUnavailable
        }
        guard isDirectory else { throw SelectedFolderError.invalidFolder }

        let standardizedURL = url.standardizedFileURL
        // Persist first so a failed write cannot leave memory ahead of disk.
        try stateStore.save(standardizedURL, to: stateFileName)
        folderURL = standardizedURL
        folderWasNotFound = false
        folderTemporarilyUnavailable = false
        folderMissingPromptAcknowledged = false
        history.recordSelection(standardizedURL)
    }

    @discardableResult
    func refresh() -> FileAvailability {
        guard let folderURL else { return .confirmedMissing }

        let availability = FileAvailability.check(folderURL)
        switch availability {
        case .available:
            guard let isDirectory = FileAvailability.isDirectory(folderURL) else {
                folderWasNotFound = false
                folderTemporarilyUnavailable = true
                return .temporarilyUnavailable
            }
            guard isDirectory else {
                folderWasNotFound = true
                folderTemporarilyUnavailable = false
                return .confirmedMissing
            }
            folderWasNotFound = false
            folderTemporarilyUnavailable = false
            folderMissingPromptAcknowledged = false
        case .confirmedMissing:
            if !folderWasNotFound {
                folderMissingPromptAcknowledged = false
            }
            folderWasNotFound = true
            folderTemporarilyUnavailable = false
        case .temporarilyUnavailable:
            folderWasNotFound = false
            folderTemporarilyUnavailable = true
        }
        return availability
    }

    @discardableResult
    func clearSelection() -> Bool {
        do {
            try stateStore.remove(stateFileName)
        } catch {
            return false
        }
        folderURL = nil
        folderWasNotFound = false
        folderTemporarilyUnavailable = false
        folderMissingPromptAcknowledged = false
        return true
    }

    func acknowledgeFolderNotFound() {
        folderMissingPromptAcknowledged = true
    }

    private func restore() {
        guard let savedURL = stateStore.load(URL.self, from: stateFileName) else {
            folderURL = nil
            return
        }

        folderURL = savedURL.standardizedFileURL
        _ = refresh()

        if folderURL != nil,
           FileAvailability.check(savedURL) == .available,
           FileAvailability.isDirectory(savedURL) == true,
           !history.contains(savedURL) {
            history.recordSelection(savedURL)
        }
    }
}

enum SelectedFolderError: LocalizedError {
    case invalidFolder
    case temporarilyUnavailable

    var errorDescription: String? {
        switch self {
        case .invalidFolder:
            return "The selected location is not a valid folder."
        case .temporarilyUnavailable:
            return "The selected folder is temporarily unavailable. Check that its volume is connected and accessible."
        }
    }
}

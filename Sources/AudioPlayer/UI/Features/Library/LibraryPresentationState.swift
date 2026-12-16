import Foundation
import Observation
import SwiftUI

enum LibrarySource: Hashable {
    case history
    case selectedFolder
    case browser
}

/// Transient state shared by the three Library source sections.
/// Domain records and persistence remain owned by AppController's stores.
@MainActor
@Observable
final class LibraryPresentationState {
    var selectedSource: LibrarySource

    var selectedTrackID: URL?
    var activatedTrackID: URL?
    var quickSearchTargetID: URL?
    let quickSearchController = QuickSearchController()

    var selectedHistoryID: URL?
    var activatedHistoryID: URL?

    var libraryTransitionID = UUID()
    var historyTransitionID = UUID()
    var browserTransitionID = UUID()
    var recentFoldersTransitionID = UUID()

    var isRefreshingHistory = false
    var isRefreshingLibrary = false
    var historyRefreshGeneration = UUID()
    var libraryRefreshGeneration = UUID()

    var specificFileErrorMessage: String?
    var lastSelectedFolderPromptKey: String?
    var lastBrowserPromptKey: String?

    init(selectedSource: LibrarySource) {
        self.selectedSource = selectedSource
    }
}

typealias LibraryTrackContextMenuBuilder = (
    URL,
    @escaping () -> Void,
    (() -> Void)?
) -> AnyView

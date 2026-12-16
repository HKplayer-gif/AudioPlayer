import Foundation

@MainActor
enum LibraryQuickSearchCoordinator {
    static func perform(
        query: String,
        source: LibrarySource,
        appController: AppController,
        presentation: LibraryPresentationState
    ) {
        presentation.quickSearchTargetID = nil
        let caseSensitive = appController.settings.quickSearchCaseSensitive

        guard !query.isEmpty else {
            presentation.selectedTrackID = nil
            presentation.selectedHistoryID = nil
            return
        }

        switch source {
        case .history:
            let match = appController.history.sortedRecords.first { record in
                quickSearchMatches(
                    query: query,
                    title: record.url.deletingPathExtension().lastPathComponent,
                    caseSensitive: caseSensitive
                )
            }

            presentation.selectedHistoryID = match?.id
            presentation.selectedTrackID = nil
            presentation.quickSearchTargetID = match?.id

        case .selectedFolder:
            let match = appController.library.sortedTracks.first { track in
                quickSearchMatches(
                    query: query,
                    title: track.title,
                    caseSensitive: caseSensitive
                )
            }

            presentation.selectedTrackID = match?.id
            presentation.selectedHistoryID = nil
            presentation.quickSearchTargetID = match?.id

        case .browser:
            let match = appController.browser.track.flatMap { track in
                quickSearchMatches(
                    query: query,
                    title: track.title,
                    caseSensitive: caseSensitive
                ) ? track : nil
            }

            presentation.selectedTrackID = match?.id
            presentation.selectedHistoryID = nil
            presentation.quickSearchTargetID = match?.id
        }
    }

    private static func quickSearchMatches(
        query: String,
        title: String,
        caseSensitive: Bool
    ) -> Bool {
        if caseSensitive {
            return title.hasPrefix(query)
        }

        return title.lowercased().hasPrefix(query.lowercased())
    }
}

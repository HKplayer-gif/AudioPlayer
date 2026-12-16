import AppKit
import SwiftUI

@MainActor
struct LibraryHistoryActionsCoordinator {
    let appController: AppController
    let presentation: LibraryPresentationState
    let dialogManager: DialogManager
    let visualStyle: VisualStyleContext

    private var availabilityPresenter: LibraryAvailabilityPresenter {
        LibraryAvailabilityPresenter(
            appController: appController,
            dialogManager: dialogManager,
            presentation: presentation,
            visualStyle: visualStyle
        )
    }

    func refreshHistory() {
        presentation.quickSearchController.clear()
        presentation.quickSearchTargetID = nil
        let refreshGeneration = UUID()
        presentation.historyRefreshGeneration = refreshGeneration
        presentation.isRefreshingHistory = true
        presentation.historyTransitionID = UUID()

        Task { @MainActor in

            try? await Task.sleep(
                nanoseconds: 120_000_000
            )

            guard !Task.isCancelled,
                  presentation.historyRefreshGeneration == refreshGeneration else {
                return
            }

            let missingURLs = appController.history.refresh()
            for url in missingURLs {
                availabilityPresenter.presentMissingHistoryDialog(url)
            }
            guard presentation.historyRefreshGeneration == refreshGeneration else {
                return
            }
            presentation.isRefreshingHistory = false
        }
    }

    func refreshLibrary() {
        presentation.quickSearchController.clear()
        presentation.quickSearchTargetID = nil

        let refreshGeneration = UUID()
        presentation.libraryRefreshGeneration = refreshGeneration

        let availability = appController.selectedFolder.refresh()
        if availability == .available {
            presentation.lastSelectedFolderPromptKey = nil
        }
        guard availability == .available,
              let folderURL = appController.selectedFolder.folderURL else {
            appController.library.clear()
            presentation.isRefreshingLibrary = false
            if availability == .confirmedMissing {
                availabilityPresenter.presentMissingSelectedFolderDialog()
            } else if availability == .temporarilyUnavailable {
                availabilityPresenter.presentTemporaryFolderUnavailableDialog()
            }
            return
        }

        presentation.isRefreshingLibrary = true

        Task { @MainActor in
            await appController.library.refresh(
                from: folderURL
            )

            guard presentation.libraryRefreshGeneration == refreshGeneration else {
                return
            }
            presentation.libraryTransitionID = UUID()
            presentation.isRefreshingLibrary = false
        }
    }
    func removeHistoryRecord(_ url: URL) {
        appController.history.remove(url)
        if presentation.selectedHistoryID == url {
            presentation.selectedHistoryID = nil
        }
        if presentation.activatedHistoryID == url {
            presentation.activatedHistoryID = nil
        }
        presentation.historyTransitionID = UUID()
    }

    func playHistoryRecord(_ url: URL) {
        presentation.selectedHistoryID = url
        let availability = appController.playHistory(url)
        switch availability {
        case .available:
            break
        case .confirmedMissing:
            availabilityPresenter.presentMissingHistoryDialog(url)
        case .temporarilyUnavailable:
            availabilityPresenter.presentTemporaryUnavailableDialog(
                title: "History File Temporarily Unavailable",
                message: "The file cannot currently be accessed. The History record has been kept. Check the external volume or file permissions."
            )
        }
    }
}

import AppKit
import SwiftUI

@MainActor
struct LibraryFileActionsCoordinator {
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

    func chooseFile() {
        let panel = NSOpenPanel()
        panel.canChooseFiles = true
        panel.canChooseDirectories = false
        panel.allowsMultipleSelection = false
        panel.canCreateDirectories = false
        panel.prompt = "Select"

        guard panel.runModal() == .OK,
              let url = panel.url else {
            return
        }

        Task { @MainActor in
            if await appController.browser.select(url) {
                presentation.browserTransitionID = UUID()
                presentation.selectedTrackID = nil
                presentation.activatedTrackID = nil
            } else {
                presentation.specificFileErrorMessage =
                    "The selected file could not be loaded as audio."
            }
        }
    }

    func selectRecentFolder(_ url: URL) {
        do {
            try appController.selectedFolder.select(url)
            presentation.lastSelectedFolderPromptKey = nil

            if let folderURL = appController.selectedFolder.folderURL {
                appController.library.clear()
                presentation.libraryTransitionID = UUID()

                Task { @MainActor in
                    await appController.library.refresh(from: folderURL)
                }
            }
        } catch SelectedFolderError.temporarilyUnavailable {
            availabilityPresenter.presentTemporaryUnavailableDialog(
                title: "Folder Temporarily Unavailable",
                message: "The folder cannot currently be accessed. Check that its volume is connected and that Audio Player has permission to read it. The Recent Folder entry has been kept."
            )
        } catch {
            availabilityPresenter.presentMissingRecentFolderDialog(url)
        }
    }

    func chooseFolder() {
        let panel = NSOpenPanel()
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.allowsMultipleSelection = false
        panel.canCreateDirectories = false
        panel.prompt = "Choose"

        guard panel.runModal() == .OK,
              let url = panel.url else {
            return
        }

        do {
            try appController.selectedFolder.select(url)
            presentation.lastSelectedFolderPromptKey = nil

            guard let folderURL = appController.selectedFolder.folderURL else {
                return
            }

            appController.library.clear()
            presentation.libraryTransitionID = UUID()

            Task { @MainActor in
                await appController.library.refresh(from: folderURL)
            }
        } catch SelectedFolderError.temporarilyUnavailable {
            availabilityPresenter.presentTemporaryUnavailableDialog(
                title: "Folder Temporarily Unavailable",
                message: "The selected folder became inaccessible. The previous saved folder reference has been retained."
            )
        } catch {
            availabilityPresenter.presentTemporaryUnavailableDialog(
                title: "Unable to Select Folder",
                message: "The selected location is not a valid folder. The previous saved folder reference has been retained."
            )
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
            await appController.library.refresh(from: folderURL)

            guard presentation.libraryRefreshGeneration == refreshGeneration else {
                return
            }
            presentation.libraryTransitionID = UUID()
            presentation.isRefreshingLibrary = false
        }
    }
}

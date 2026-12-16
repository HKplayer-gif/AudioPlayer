import SwiftUI

@MainActor
struct LibraryAvailabilityPresenter {
    let appController: AppController
    let dialogManager: DialogManager
    let presentation: LibraryPresentationState
    let visualStyle: VisualStyleContext

    func presentPendingFolderStatus() {
        if appController.selectedFolder.folderWasNotFound {
            presentMissingSelectedFolderDialog()
        } else if appController.selectedFolder.folderTemporarilyUnavailable {
            presentTemporaryFolderUnavailableDialog()
        }
    }

    func presentMissingSelectedFolderDialog() {
        guard appController.selectedFolder.folderWasNotFound,
              !appController.selectedFolder.folderMissingPromptAcknowledged,
              let folderURL = appController.selectedFolder.folderURL else { return }
        let promptKey = "missing:\(folderURL.path)"
        guard presentation.lastSelectedFolderPromptKey != promptKey else { return }
        presentation.lastSelectedFolderPromptKey = promptKey
        dialogManager.present(
            DialogModel(
                title: "Folder Not Found",
                message: "The selected folder is confirmed missing. Keep its saved reference in case it returns, or remove this Selected Folder reference?",
                actions: [
                    DialogAction("Keep Reference", role: .cancel) {
                        appController.selectedFolder.acknowledgeFolderNotFound()
                    },
                    DialogAction("Remove Reference", role: .destructive) {
                        if appController.selectedFolder.clearSelection() {
                            presentation.lastSelectedFolderPromptKey = nil
                            appController.library.clear()
                            presentation.selectedTrackID = nil
                            presentation.activatedTrackID = nil
                        } else {
                            presentTemporaryUnavailableDialog(
                                title: "Unable to Remove Reference",
                                message: "Audio Player could not update its saved folder state. The existing reference has been retained."
                            )
                        }
                    }
                ]
            ),
            visualMode: visualStyle.usesEnhancedAppearance ? .animation : .standard
        )
    }

    func presentTemporaryFolderUnavailableDialog() {
        guard appController.selectedFolder.folderTemporarilyUnavailable,
              let folderURL = appController.selectedFolder.folderURL else { return }
        let promptKey = "unavailable:\(folderURL.path)"
        guard presentation.lastSelectedFolderPromptKey != promptKey else { return }
        presentation.lastSelectedFolderPromptKey = promptKey
        presentTemporaryUnavailableDialog(
            title: "Folder Temporarily Unavailable",
            message: "The selected folder cannot currently be accessed. Check that its volume is connected and that Audio Player has permission to read it. The saved reference has been kept."
        )
    }

    func presentTemporaryUnavailableDialog(
        title: String,
        message: String
    ) {
        dialogManager.present(
            DialogModel(
                title: title,
                message: message,
                actions: [DialogAction("OK") {}]
            ),
            visualMode: visualStyle.usesEnhancedAppearance ? .animation : .standard
        )
    }

    func presentMissingHistoryDialog(_ url: URL) {
        let title = url.deletingPathExtension().lastPathComponent
        dialogManager.present(
            DialogModel(
                title: "History File Missing",
                message: "\(title) is confirmed missing. Keep this History record, or remove only this record?",
                actions: [
                    DialogAction("Keep Record", role: .cancel) {},
                    DialogAction("Remove Record", role: .destructive) {
                        appController.history.remove(url)
                        if presentation.selectedHistoryID == url { presentation.selectedHistoryID = nil }
                        if presentation.activatedHistoryID == url { presentation.activatedHistoryID = nil }
                        presentation.historyTransitionID = UUID()
                    }
                ]
            ),
            visualMode: visualStyle.usesEnhancedAppearance ? .animation : .standard
        )
    }

    func presentMissingRecentFolderDialog(_ url: URL) {
        let name = url.lastPathComponent
        dialogManager.present(
            DialogModel(
                title: "Recent Folder Not Found",
                message: "\(name) is confirmed missing. Keep this Recent Folder entry, or remove only this entry?",
                actions: [
                    DialogAction("Keep Entry", role: .cancel) {},
                    DialogAction("Remove Entry", role: .destructive) {
                        appController.selectedFolder.history.delete(url)
                        presentation.recentFoldersTransitionID = UUID()
                    }
                ]
            ),
            visualMode: visualStyle.usesEnhancedAppearance ? .animation : .standard
        )
    }

    func presentPendingBrowserStatus() {
        handleBrowserAvailability(appController.browser.availability)
    }

    func handleBrowserAvailability(_ availability: FileAvailability) {
        guard let fileURL = appController.browser.fileURL else { return }
        switch availability {
        case .available:
            presentation.lastBrowserPromptKey = nil
        case .confirmedMissing:
            let promptKey = "missing:\(fileURL.path)"
            guard presentation.lastBrowserPromptKey != promptKey else { return }
            presentation.lastBrowserPromptKey = promptKey
            dialogManager.present(
                DialogModel(
                    title: "Specific File Not Found",
                    message: "The saved file is confirmed missing. Keep its reference in case it returns, or remove this Specific File reference?",
                    actions: [
                        DialogAction("Keep Reference", role: .cancel) {},
                        DialogAction("Remove Reference", role: .destructive) {
                            appController.browser.clear()
                            presentation.selectedTrackID = nil
                            presentation.activatedTrackID = nil
                        }
                    ]
                ),
                visualMode: visualStyle.usesEnhancedAppearance ? .animation : .standard
            )
        case .temporarilyUnavailable:
            let promptKey = "unavailable:\(fileURL.path)"
            guard presentation.lastBrowserPromptKey != promptKey else { return }
            presentation.lastBrowserPromptKey = promptKey
            presentTemporaryUnavailableDialog(
                title: "Specific File Temporarily Unavailable",
                message: "The saved file cannot currently be read. Its reference has been kept. Check the external volume and file permissions."
            )
        }
    }
}

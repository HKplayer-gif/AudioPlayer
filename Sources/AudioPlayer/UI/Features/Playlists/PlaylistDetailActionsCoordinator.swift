import SwiftUI
import UniformTypeIdentifiers
import AppKit

@MainActor
struct PlaylistDetailActionsCoordinator {
    let appController: AppController
    let playlistID: UUID
    let presentation: PlaylistDetailPresentationState

    func addFilesToPlaylist(
        _ urls: [URL]
    ) {
        Task { @MainActor in
            let result = await appController.playlists.add(
                urls,
                to: playlistID,
                allowsDuplicates: appController.settings.allowDuplicatePlaylistItems
            )

            presentation.failedAddURLs = result.failedURLs
            presentation.duplicateAddURLs = result.duplicateURLs
            presentation.listTransitionID = UUID()

            if !presentation.failedAddURLs.isEmpty {
                presentation.activeAddAlert = .failed
            } else if !presentation.duplicateAddURLs.isEmpty {
                presentation.activeAddAlert = .duplicate
            }
        }
    }

    func chooseFilesForPlaylist() {
        let panel = NSOpenPanel()
        panel.canChooseFiles = true
        panel.canChooseDirectories = false
        panel.allowsMultipleSelection = true
        panel.canCreateDirectories = false
        panel.prompt = "Add"

        guard panel.runModal() == .OK else {
            return
        }

        guard !panel.urls.isEmpty else {
            return
        }

        addFilesToPlaylist(panel.urls)
    }



    func handleDroppedFiles(
        _ providers: [NSItemProvider]
    ) {
        Task { @MainActor in
            let urls = await DroppedURLLoader.load(from: providers)

            guard !urls.isEmpty else {
                return
            }

            addFilesToPlaylist(urls)
        }
    }

    var canSelectAll: Bool {
        guard let playlist = appController.playlists.playlist(with: playlistID) else {
            return false
        }
        return presentation.canSelectAll(in: playlist.items)
    }

    var canDeselectAll: Bool {
        presentation.canDeselectAll
    }

    func toggleSelection(
        _ itemID: UUID,
        isShiftPressed: Bool
    ) {
        guard let playlist = appController.playlists.playlist(with: playlistID) else {
            return
        }
        presentation.toggleSelection(
            itemID,
            isShiftPressed: isShiftPressed,
            in: playlist.items
        )
    }

    func selectAll() {
        guard let playlist = appController.playlists.playlist(with: playlistID) else {
            return
        }
        presentation.selectAll(in: playlist.items)
    }

    func deselectAll() {
        presentation.deselectAll()
    }

    // MARK: - Playlist Actions

    func refreshPlaylist() {
        appController.playlists.refresh(playlistID)
        presentation.listTransitionID = UUID()
    }

    func cleanPlaylist() {

        appController.playlists.removeMissing(
            from: playlistID
        )
    }

    func requestDelete(for itemID: UUID) {
        presentation.pendingDeleteItemIDs =
            presentation.selectedItemIDs.contains(itemID)
            ? presentation.selectedItemIDs
            : [itemID]

        presentation.showDeleteItemsConfirmation = true
    }

    func deletePendingItems() {
        guard !presentation.pendingDeleteItemIDs.isEmpty else {
            return
        }

        let itemIDs = presentation.pendingDeleteItemIDs

        appController.playlists.remove(
            Array(itemIDs),
            from: playlistID
        )

        presentation.selectedItemIDs.subtract(itemIDs)
        presentation.selectionAnchorID = nil
        presentation.pendingDeleteItemIDs.removeAll()
    }
}

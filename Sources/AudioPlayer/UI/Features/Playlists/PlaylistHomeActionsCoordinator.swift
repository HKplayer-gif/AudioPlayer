import SwiftUI

@MainActor
struct PlaylistHomeActionsCoordinator {
    let appController: AppController
    let presentation: PlaylistHomePresentationState

    func createPlaylist() {

        let usedNames = Set(
            appController.playlists.playlists.map {
                $0.name
            }
        )

        var index = 1

        while usedNames.contains(
            "Playlist \(index)"
        ) {
            index += 1
        }

        guard let playlist =
                appController.playlists.create(
                    name: "Playlist \(index)"
                )
        else {
            return
        }

        presentation.selectedPlaylistID = playlist.id
    }

    func prepareRename() {

        guard let selectedID = presentation.selectedPlaylistID,
              let playlist =
                appController.playlists.playlist(
                    with: selectedID
                )
        else {
            return
        }

        presentation.renameText = playlist.name
        presentation.showRenameSheet = true
    }

    func renameSelectedPlaylist() {

        guard let selectedID = presentation.selectedPlaylistID else {
            return
        }

        let trimmedName =
            presentation.renameText.trimmingCharacters(
                in: .whitespacesAndNewlines
            )

        guard !trimmedName.isEmpty else {
            return
        }

        appController.playlists.rename(
            selectedID,
            to: trimmedName
        )
    }

    func moveSelectedPlaylistToTop() {

        guard let selectedID = presentation.selectedPlaylistID else {
            return
        }

        appController.playlists.movePlaylistToTop(
            selectedID
        )
    }

    func moveSelectedPlaylistToBottom() {

        guard let selectedID = presentation.selectedPlaylistID else {
            return
        }

        appController.playlists.movePlaylistToBottom(
            selectedID
        )
    }

    func requestDelete() {
        presentation.showDeleteConfirmation = true
    }

    func deleteSelectedPlaylist() {

        guard let selectedID = presentation.selectedPlaylistID else {
            return
        }

        guard appController.playlists.playlist(
            with: selectedID
        ) != nil else {

            presentation.selectedPlaylistID = nil
            return
        }

        appController.playlists.delete(
            selectedID
        )

        presentation.selectedPlaylistID = nil
    }
}

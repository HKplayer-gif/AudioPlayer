import SwiftUI

struct PlaylistHomeView: View {

    @Environment(AppController.self) private var appController

    @State private var presentation = PlaylistHomePresentationState()


    private var actions: PlaylistHomeActionsCoordinator {
        PlaylistHomeActionsCoordinator(
            appController: appController,
            presentation: presentation
        )
    }

    var body: some View {

        Group {

            if let activePlaylistID = presentation.activePlaylistID {

                PlaylistDetailView(
                    playlistID: activePlaylistID,
                    onBack: {
                        presentation.activePlaylistID = nil
                    }
                )

            } else {

                PlaylistHomeContentView(
                    presentation: presentation,
                    onCreatePlaylist: actions.createPlaylist,
                    onPrepareRename: actions.prepareRename,
                    onMoveToTop: actions.moveSelectedPlaylistToTop,
                    onMoveToBottom: actions.moveSelectedPlaylistToBottom,
                    onRequestDelete: actions.requestDelete
                )
            }
        }
        .frame(
            maxWidth: .infinity,
            maxHeight: .infinity
        )
        .alert(
            "Delete Playlist?",
            isPresented: $presentation.showDeleteConfirmation
        ) {

            Button("Cancel", role: .cancel) {}

            Button("Delete", role: .destructive) {
                actions.deleteSelectedPlaylist()
            }

        } message: {

            GlowText(
                "This will permanently delete the selected playlist."
            )
        }
        .sheet(
            isPresented: $presentation.showRenameSheet,
            onDismiss: {
                presentation.renameText = ""
            }
        ) {

            PlaylistRenameSheet(
                name: $presentation.renameText,
                onConfirm: {
                    actions.renameSelectedPlaylist()
                    presentation.showRenameSheet = false
                },
                onCancel: {
                    presentation.showRenameSheet = false
                }
            )
        }
    }


}

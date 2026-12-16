import SwiftUI

struct PlaylistHomeContentView: View {
    @Environment(AppController.self) private var appController

    @Bindable var presentation: PlaylistHomePresentationState
    let onCreatePlaylist: () -> Void
    let onPrepareRename: () -> Void
    let onMoveToTop: () -> Void
    let onMoveToBottom: () -> Void
    let onRequestDelete: () -> Void

    var body: some View {

        VStack(spacing: 0) {

            PlaylistHomeToolbarView(
                presentation: presentation,
                onPrepareRename: onPrepareRename,
                onMoveToTop: onMoveToTop,
                onMoveToBottom: onMoveToBottom,
                onRequestDelete: onRequestDelete,
                onCreatePlaylist: onCreatePlaylist
            )
            .padding(.horizontal, 20)
            .padding(.vertical, 16)

            Divider()

            if appController.playlists.playlists.isEmpty {

                PlaylistEmptyStateView(onCreatePlaylist: onCreatePlaylist)

            } else {

                ScrollView {

                    LazyVStack(
                        spacing: 0
                    ) {

                        ForEach(
                            appController.playlists.playlists
                        ) { playlist in

                            playlistRow(
                                playlist
                            )

                            Divider()
                                .padding(.leading, 56)
                        }
                    }
                    .background(GlowLaserScrollViewBridge())
                }
            }
        }
        .frame(
            maxWidth: .infinity,
            maxHeight: .infinity
        )
    }

    private func playlistRow(_ playlist: Playlist) -> some View {

        PlaylistHomeRow(
            playlist: playlist,
            isSelected:
                presentation.selectedPlaylistID == playlist.id,

            onSelect: {
                presentation.selectedPlaylistID = playlist.id
            },

            onActivate: {
                presentation.selectedPlaylistID = playlist.id
                presentation.activePlaylistID = playlist.id
            }
        )
.contextMenu {
    Button("Play") {
        presentation.selectedPlaylistID = playlist.id

        guard
            let firstItem = playlist.items.first
        else {
            return
        }

        appController.playPlaylistTrack(
            firstItem.id,
            in: playlist.id
        )
    }
    .disabled(playlist.items.isEmpty)

    Button("Open") {
        presentation.selectedPlaylistID = playlist.id
        presentation.activePlaylistID = playlist.id
    }

    Button("Rename") {
        presentation.selectedPlaylistID = playlist.id
        onPrepareRename()
    }

    Divider()

    Button("Delete", role: .destructive) {
        presentation.selectedPlaylistID = playlist.id
        presentation.showDeleteConfirmation = true
    }
}

    }
}

import SwiftUI

struct PlaylistHomeToolbarView: View {
    @Environment(AppController.self) private var appController
    @Bindable var presentation: PlaylistHomePresentationState

    let onPrepareRename: () -> Void
    let onMoveToTop: () -> Void
    let onMoveToBottom: () -> Void
    let onRequestDelete: () -> Void
    let onCreatePlaylist: () -> Void

    var body: some View {
            HStack {

                GlowText("Playlists")
                    .font(.title2)
                    .fontWeight(.semibold)

                Spacer()

                Button {
                    guard presentation.selectedPlaylistID != nil else {
                        return
                    }

                    onPrepareRename()
                } label: {
                    Label(
                        "Rename",
                        systemImage: "pencil"
                    )
                }
                .foregroundStyle(
                    presentation.selectedPlaylistID == nil
                    ? Color.secondary
                    : Color.primary
                )

                                .disabled(presentation.selectedPlaylistID == nil)
Menu {
                    Button {
                        onMoveToTop()
                    } label: {
                        Label(
                            "Top",
                            systemImage: "arrow.up.to.line"
                        )
                    }

                    Button {
                        onMoveToBottom()
                    } label: {
                        Label(
                            "Bottom",
                            systemImage: "arrow.down.to.line"
                        )
                    }
                } label: {
                    Label(
                        "Move",
                        systemImage: "arrow.up.arrow.down"
                    )
                }
                .foregroundStyle(
                    presentation.selectedPlaylistID == nil
                    ? Color.secondary
                    : Color.primary
                )

                                .disabled(presentation.selectedPlaylistID == nil)
Button {
                    guard presentation.selectedPlaylistID != nil else {
                        return
                    }

                    onRequestDelete()
                } label: {
                    Label(
                        "Delete Playlist",
                        systemImage: "trash"
                    )
                }
                .foregroundStyle(
                    presentation.selectedPlaylistID == nil
                    ? Color.secondary
                    : Color.red
                )

                                .tint(.red)
                .disabled(presentation.selectedPlaylistID == nil)
Button {
                    onCreatePlaylist()
                } label: {
                    Label(
                        "Create Playlist",
                        systemImage: "plus"
                    )
                }
                .disabled(
                    appController.playlists.playlists.count
                        >= PlaylistStore.maximumPlaylistCount
                )
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 16)
    }
}

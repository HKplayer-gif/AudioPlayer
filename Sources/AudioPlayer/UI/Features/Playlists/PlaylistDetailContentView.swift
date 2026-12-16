import SwiftUI
import UniformTypeIdentifiers

struct PlaylistDetailContentView: View {
    @Environment(AppController.self) private var appController

    let playlistID: UUID
    let playlist: Playlist?
    @Bindable var presentation: PlaylistDetailPresentationState
    let onToggleSelection: (UUID, Bool) -> Void
    let onRequestDelete: (UUID) -> Void
    let onDropFiles: ([NSItemProvider]) -> Void

    @ViewBuilder
    var body: some View {

        if let playlist {

            if playlist.items.isEmpty {

                emptyContent

            } else {

                playlistList(
                    playlist
                )
            }

        } else {

            GlowText("Playlist Not Found")
                .foregroundStyle(.secondary)
                .frame(
                    maxWidth: .infinity,
                    maxHeight: .infinity
                )
        }
    }

    private var emptyContent: some View {

        VStack(spacing: 10) {

            Image(
                systemName:
                    "music.note.list"
            )
            .font(.system(size: 32))
            .foregroundStyle(.secondary)

            GlowText("Playlist is Empty")
                .font(.title3)

            GlowText(
                "Add songs to this playlist "
                + "to get started."
            )
            .foregroundStyle(.secondary)
        }
        .frame(
            maxWidth: .infinity,
            maxHeight: .infinity
        )
    }

    private func playlistList(
        _ playlist: Playlist
    ) -> some View {
        ScrollView {
            LazyVStack(
                alignment: .leading,
                spacing: 0
            ) {
                ListTransition(
                    items: playlist.items,
                    isInteractionEnabled: { _ in
                        true
                    },
                    isRapidScrolling: false,
                    transitionID: presentation.listTransitionID
                ) { item, _ in
                    LibraryRow(
                        title:
                            item.url
                                .deletingPathExtension()
                                .lastPathComponent,
                        isSelected:
                            presentation.mode == .select
                            && presentation.selectedItemIDs.contains(item.id),
                        isActivated:
                            presentation.mode == .normal
                            && appController.currentPlaylistItemID
                                == item.id,
                        isInteractionEnabled: true,
                        allowsDoubleClick:
                            presentation.mode != .select,
                        showsSelectionIndicator:
                            presentation.mode == .select,
                        onSelect: { isShiftPressed in
                            if presentation.mode == .select {
                                onToggleSelection(
                                    item.id,
                                    isShiftPressed
                                )
                            }
                        },
onActivate: {
                            guard presentation.mode == .normal else {
                                return
                            }

                            appController.playPlaylistTrack(
                                item.id,
                                in: playlistID
                            )
                        }
                    )
                                        .contextMenu {
                        Button("Play") {
                            appController.playPlaylistTrack(
                                item.id,
                                in: playlistID
                            )
                        }

                        Button("Show in Folder") {
                            FinderUtility.reveal(item.url)
                        }

                        Divider()

                        Button(
                            "Delete from Playlist",
                            role: .destructive
                        ) {
                            onRequestDelete(item.id)
                        }
                    }
.overlay(alignment: .bottom) {
                        Divider()
                            .padding(.leading, 52)
                    }
                }
                .background(GlowLaserScrollViewBridge())
            }
        }
        .contentShape(Rectangle())
        .overlay {
            if presentation.isPlaylistDropTargeted {
                Image(systemName: "plus.circle.fill")
                    .font(.system(size: 30))
                    .foregroundStyle(.green)
                    .shadow(radius: 8)
                    .allowsHitTesting(false)
            }
        }
        .onDrop(
            of: [UTType.fileURL],
            isTargeted: $presentation.isPlaylistDropTargeted
        ) { providers in
            onDropFiles(providers)
            return true
        }

    }
}

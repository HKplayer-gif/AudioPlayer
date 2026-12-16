import SwiftUI
import UniformTypeIdentifiers

struct PlaylistNormalHeaderView: View {
    @Environment(AppController.self) private var appController
    let playlistID: UUID
    @Bindable var presentation: PlaylistDetailPresentationState
    let onAddFiles: () -> Void
    let onDropFiles: ([NSItemProvider]) -> Void
    let onBack: () -> Void

    var body: some View {


        HStack {

            Spacer()

            if let playlist =
                appController.playlists.playlist(
                    with: playlistID
                ) {

                GlowText(playlist.name)
                    .font(.title2)
                    .fontWeight(.semibold)
                    .lineLimit(1)

            } else {

                GlowText("Playlist Not Found")
                    .font(.title2)
                    .fontWeight(.semibold)
            }

            Spacer()

            HStack(spacing: 8) {

                Button {
                    onAddFiles()
                } label: {
                    Label(
                        "Add",
                        systemImage: "plus"
                    )
                    .foregroundStyle(
                        presentation.isAddDropTargeted
                            ? .white
                            : .primary
                    )
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(
                    presentation.isAddDropTargeted
                        ? Color.green
                        : Color.clear
                )
                .clipShape(
                    RoundedRectangle(
                        cornerRadius: 6
                    )
                )
                .onDrop(
                    of: [UTType.fileURL],
                    isTargeted: $presentation.isAddDropTargeted
                ) { providers in
                    onDropFiles(providers)
                    return true
                }

                Button {
                    presentation.mode = .more
                } label: {
                    Label(
                        "More",
                        systemImage: "ellipsis"
                    )
                }

                Button {
                    guard let playlist =
                        appController.playlists.playlist(
                            with: playlistID
                        ),
                        let firstItem = playlist.items.first
                    else {
                        return
                    }

                    appController.playPlaylistTrack(
                        firstItem.id,
                        in: playlistID
                    )
                } label: {
                    Label(
                        "Play",
                        systemImage: "play.fill"
                    )
                }

                Button {
                    onBack()
                } label: {
                    Label(
                        "Back",
                        systemImage: "chevron.left"
                    )
                }
            }
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 16)
    }
}

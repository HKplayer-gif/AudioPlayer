import SwiftUI

struct PlaylistEmptyStateView: View {
    let onCreatePlaylist: () -> Void

    var body: some View {
                VStack(spacing: 10) {

                    Image(
                        systemName:
                            "music.note.list"
                    )
                    .font(.system(size: 32))
                    .foregroundStyle(.secondary)

                    GlowText("No Playlists")
                        .font(.title3)

                    GlowText(
                        "Create a playlist to get started."
                    )
                    .foregroundStyle(.secondary)

                    Button("Create Playlist") {
                        onCreatePlaylist()
                    }
                    .padding(.top, 4)
                }
                .frame(
                    maxWidth: .infinity,
                    maxHeight: .infinity
                )
    }
}

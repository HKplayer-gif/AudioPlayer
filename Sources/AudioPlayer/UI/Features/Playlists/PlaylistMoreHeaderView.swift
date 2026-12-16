import SwiftUI
import UniformTypeIdentifiers

struct PlaylistMoreHeaderView: View {
    @Environment(AppController.self) private var appController
    let playlistID: UUID
    @Bindable var presentation: PlaylistDetailPresentationState
    let onRefresh: () -> Void
    let onBack: () -> Void

    var body: some View {


        HStack(spacing: 8) {

            Button {
                presentation.showCleanPlaylistConfirmation = true
            } label: {
                Label(
                    "Remove All Unavailable Tracks",
                    systemImage: "exclamationmark.triangle"
                )
            }

                        .tint(.red)
            .disabled(
                appController.playlists
                    .playlist(with: playlistID)?
                    .items.isEmpty ?? true
            )
Button {
                onRefresh()
            } label: {
                Label(
                    "Refresh",
                    systemImage: "arrow.clockwise"
                )
            }

            Button {
                presentation.selectedItemIDs.removeAll()

                presentation.mode = .select
            } label: {
                Label(
                    "Select",
                    systemImage: "checkmark.circle"
                )
            }

                        .disabled(
                appController.playlists
                    .playlist(with: playlistID)?
                    .items.isEmpty ?? true
            )
Spacer()

            Button {
                presentation.mode = .normal
            } label: {
                Label(
                    "Cancel",
                    systemImage: "xmark"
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
        .padding(.horizontal, 20)
        .padding(.vertical, 16)
    }
}

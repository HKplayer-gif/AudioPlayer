import SwiftUI
import UniformTypeIdentifiers

struct PlaylistSelectHeaderView: View {
    @Environment(AppController.self) private var appController
    let playlistID: UUID
    @Bindable var presentation: PlaylistDetailPresentationState
    let canSelectAll: Bool
    let canDeselectAll: Bool
    let onSelectAll: () -> Void
    let onDeselectAll: () -> Void
    let onBack: () -> Void

    var body: some View {


        HStack(spacing: 8) {

            Menu {
                Button("Top") {
                    guard !presentation.selectedItemIDs.isEmpty else {
                        return
                    }

                    appController.playlists.moveToTop(
                        Array(presentation.selectedItemIDs),
                        in: playlistID
                    )
                }

                Button("Bottom") {
                    guard !presentation.selectedItemIDs.isEmpty else {
                        return
                    }

                    appController.playlists.moveToBottom(
                        Array(presentation.selectedItemIDs),
                        in: playlistID
                    )
                }
            } label: {
                Label(
                    "Move",
                    systemImage: "arrow.up.and.down"
                )
            }
            .disabled(presentation.selectedItemIDs.isEmpty)

            Button {
                onSelectAll()
            } label: {
                Label(
                    "Select All",
                    systemImage: "checkmark.circle"
                )
            }
            .disabled(!canSelectAll)

            Button {
                onDeselectAll()
            } label: {
                Label(
                    "Deselect All",
                    systemImage: "circle"
                )
            }
            .disabled(!canDeselectAll)

            Button {
                presentation.pendingDeleteItemIDs = presentation.selectedItemIDs
                presentation.showDeleteItemsConfirmation = true
            } label: {
                Label(
                    "Delete",
                    systemImage: "trash"
                )
            }
            .tint(.red)
            .disabled(presentation.selectedItemIDs.isEmpty)

            Spacer()

            Button {
                presentation.selectedItemIDs.removeAll()

                presentation.mode = .more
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

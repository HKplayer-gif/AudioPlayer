import SwiftUI
import UniformTypeIdentifiers
import AppKit

struct PlaylistDetailView: View {

    @Environment(AppController.self) private var appController

    let playlistID: UUID
    let onBack: () -> Void

    @State private var presentation = PlaylistDetailPresentationState()
    @State private var escapeMonitor: Any?

    private var actions: PlaylistDetailActionsCoordinator {
        PlaylistDetailActionsCoordinator(
            appController: appController,
            playlistID: playlistID,
            presentation: presentation
        )
    }

    var body: some View {

        VStack(spacing: 0) {

            PlaylistDetailHeaderView(
                playlistID: playlistID,
                presentation: presentation,
                canSelectAll: actions.canSelectAll,
                canDeselectAll: actions.canDeselectAll,
                onAddFiles: actions.chooseFilesForPlaylist,
                onDropFiles: actions.handleDroppedFiles,
                onRefresh: actions.refreshPlaylist,
                onSelectAll: actions.selectAll,
                onDeselectAll: actions.deselectAll,
                onBack: leaveDetail
            )

            Divider()

            PlaylistDetailContentView(
                playlistID: playlistID,
                playlist: appController.playlists.playlist(with: playlistID),
                presentation: presentation,
                onToggleSelection: actions.toggleSelection,
                onRequestDelete: actions.requestDelete,
                onDropFiles: actions.handleDroppedFiles
            )
        }
        .frame(
            maxWidth: .infinity,
            maxHeight: .infinity
        )
        .task {
            appController.playlists.refresh(playlistID)
            presentation.listTransitionID = UUID()
        }
        .onAppear {
            startEscapeMonitor()
        }
        .onDisappear {
            stopEscapeMonitor()
        }
        .alert(
            "Remove All Unavailable Tracks?",
            isPresented: $presentation.showCleanPlaylistConfirmation
        ) {
            Button("Cancel", role: .cancel) {}

            Button("Remove", role: .destructive) {
                actions.cleanPlaylist()
            }
        } message: {
            GlowText(
                "All unavailable tracks will be removed from this playlist."
            )
        }
        .alert(
            "Delete Selected Song(s)?",
            isPresented: $presentation.showDeleteItemsConfirmation
        ) {
            Button("Cancel", role: .cancel) {}

            Button("Delete", role: .destructive) {
                actions.deletePendingItems()
            }
        } message: {
            GlowText(
                "The selected songs will be removed from this playlist."
            )
        }


        .alert(
            presentation.activeAddAlert == .failed
                ? "File(s) Could Not Be Added"
                : "File(s) Already in Playlist",
            isPresented: Binding(
                get: {
                    presentation.activeAddAlert != nil
                },
                set: { isPresented in
                    guard !isPresented else {
                        return
                    }

                    if presentation.activeAddAlert == .failed &&
                        !presentation.duplicateAddURLs.isEmpty {
                        presentation.activeAddAlert = .duplicate
                    } else {
                        presentation.activeAddAlert = nil
                        presentation.failedAddURLs.removeAll()
                        presentation.duplicateAddURLs.removeAll()
                    }
                }
            )
        ) {
            Button("OK") {
                if presentation.activeAddAlert == .failed &&
                    !presentation.duplicateAddURLs.isEmpty {
                    presentation.activeAddAlert = .duplicate
                } else {
                    presentation.activeAddAlert = nil
                    presentation.failedAddURLs.removeAll()
                    presentation.duplicateAddURLs.removeAll()
                }
            }
        } message: {
            GlowText(
                (presentation.activeAddAlert == .failed
                    ? presentation.failedAddURLs
                    : presentation.duplicateAddURLs)
                    .map {
                        $0.lastPathComponent
                    }
                    .joined(separator: "\n")
            )
        }

}

    // MARK: - Navigation

    private func startEscapeMonitor() {
        guard escapeMonitor == nil else {
            return
        }

        escapeMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
            guard event.keyCode == 53 else {
                return event
            }

            guard appController.settings.playlistEscapeNavigationEnabled else {
                return event
            }

            handleEscapeNavigation()
            return nil
        }
    }

    private func stopEscapeMonitor() {
        guard let escapeMonitor else {
            return
        }

        NSEvent.removeMonitor(escapeMonitor)
        self.escapeMonitor = nil
    }

    private func handleEscapeNavigation() {
        // ESC dismisses exactly one active layer per press.
        // It never enters another presentation.mode and never skips intermediate modes.
        switch presentation.mode {
        case .select:
            cancelSelectMode()

        case .more:
            presentation.mode = .normal

        case .normal:
            leaveDetail()
        }
    }

    private func cancelSelectMode() {
        presentation.selectedItemIDs.removeAll()
        presentation.selectionAnchorID = nil
        presentation.mode = .more
    }

    private func leaveDetail() {
        stopEscapeMonitor()

        presentation.selectedItemIDs.removeAll()

        presentation.mode = .normal

        onBack()
    }
}

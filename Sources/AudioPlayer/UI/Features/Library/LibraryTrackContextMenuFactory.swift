import AppKit
import SwiftUI

@MainActor
struct LibraryTrackContextMenuFactory {
    let appController: AppController

    func trackContextMenu(
        url: URL,
        playAction: @escaping () -> Void,
        removeFromHistoryAction: (() -> Void)? = nil
    ) -> AnyView {
        AnyView(
            Group {
                Button("Play") {
                    playAction()
                }

                Menu("Add to Playlist") {
                    if appController.playlists.playlists.isEmpty {
                        Button("No Playlists") {}
                            .disabled(true)
                    } else {
                        ForEach(
                            appController.playlists.playlists
                        ) { playlist in
                            Button(playlist.name) {
                                Task { @MainActor in
                                    _ = await appController.playlists.add(
                                        [url],
                                        to: playlist.id,
                                        allowsDuplicates: appController.settings.allowDuplicatePlaylistItems
                                    )
                                }
                            }
                        }
                    }
                }

                Divider()

                Button("Show in Finder") {
                    FinderUtility.reveal(url)
                }

                if let removeFromHistoryAction {
                    Divider()

                    Button(
                        "Remove from History",
                        role: .destructive
                    ) {
                        removeFromHistoryAction()
                    }
                }
            }
        )
    }
}

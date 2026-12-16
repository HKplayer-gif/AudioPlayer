import SwiftUI
import AppKit

struct SelectedFolderSectionView: View {
    @Environment(AppController.self) private var appController
    @Environment(\.visualStyleContext) private var visualStyle
    let presentation: LibraryPresentationState
    let onChooseFolder: () -> Void
    let onSelectRecentFolder: (URL) -> Void
    let onRefresh: () -> Void
    let makeContextMenu: LibraryTrackContextMenuBuilder

    private func trackContextMenu(
        url: URL,
        playAction: @escaping () -> Void,
        removeFromHistoryAction: (() -> Void)? = nil
    ) -> AnyView {
        makeContextMenu(url, playAction, removeFromHistoryAction)
    }

    @ViewBuilder
    var body: some View {

        VStack(spacing: 0) {

            HStack {

                GlowText(appController.selectedFolder.folderName)
                    .font(.headline)
                .lineLimit(1)
                .truncationMode(.middle)
                .frame(
                    minWidth: 0,
                    maxWidth: .infinity,
                    alignment: .leading
                )

                Spacer()

                LibraryQuickSearchIndicator(isActive: !presentation.quickSearchController.buffer.isEmpty)

                Button {
                    onChooseFolder()
                } label: {
                    Label(
                        appController.selectedFolder.hasFolder
                            ? "Change Folder"
                            : "Choose Folder",
                        systemImage: "folder"
                    )
                }
                .modifier(EnhancedToolbarButtonChrome())

                RecentFoldersControl(
                    entries: appController.selectedFolder.history.entries,
                    selectedURL: appController.selectedFolder.folderURL,
                    onSelect: { url in
                        onSelectRecentFolder(url)
                    },
                    onChooseFolder: {
                        onChooseFolder()
                    },
                    onPin: { url in
                        appController.selectedFolder.history.pin(url)
                        presentation.recentFoldersTransitionID = UUID()
                    },
                    onUnpin: { url in
                        appController.selectedFolder.history.unpin(url)
                        presentation.recentFoldersTransitionID = UUID()
                    },
                    onDelete: { url in
                        if appController.selectedFolder.folderURL ==
                            url.standardizedFileURL {
                            appController.selectedFolder.clearSelection()
                            presentation.selectedTrackID = nil
                            presentation.activatedTrackID = nil
                        }

                        appController.selectedFolder.history.delete(url)
                        presentation.recentFoldersTransitionID = UUID()
                    }
                )
                .id(presentation.recentFoldersTransitionID)

                SortControl(
                    sortOrder: appController.library.sortOrder,
                    options: [
                        SortOption(
                            id: Library.SortOrder.nameAscending,
                            title: "Name A → Z"
                        ),
                        SortOption(
                            id: Library.SortOrder.nameDescending,
                            title: "Name Z → A"
                        )
                    ],
                    onSelect: { order in
                        appController.setLibrarySortOrder(order)
                        presentation.libraryTransitionID = UUID()
                    }
                )

                Button {
                    onRefresh()
                } label: {
                    Label(
                        "Refresh",
                        systemImage: "arrow.clockwise"
                    )
                }
                .modifier(EnhancedToolbarButtonChrome())
            }
            .padding()
            .foregroundStyle(visualStyle.usesEnhancedAppearance ? Color.white : Color.primary)
            .tint(visualStyle.usesEnhancedAppearance ? Color.white : nil)

            Divider()

            if appController.selectedFolder.hasFolder {

                if appController.selectedFolder.folderWasNotFound {
                    ContentUnavailableView {
                        Label("Folder Not Found", systemImage: "folder.badge.questionmark")
                    } description: {
                        GlowText("The saved folder reference is being kept. Reconnect the volume or choose another folder.")
                    }

                } else if appController.selectedFolder.folderTemporarilyUnavailable {
                    ContentUnavailableView {
                        Label("Folder Temporarily Unavailable", systemImage: "externaldrive.badge.exclamationmark")
                    } description: {
                        GlowText("The folder reference has been kept. Check the volume connection and file permissions.")
                    }

                } else if presentation.isRefreshingLibrary {

                    Color.clear

                } else if appController.library.sortedTracks.isEmpty {

                    ContentUnavailableView {
                        Label("No Audio Files", systemImage: "music.note")
                    } description: {
                        GlowText("No supported audio files were found in this folder.")
                    }

                } else {

                    LibraryList(
                        items: appController.library.sortedTracks,
                        transitionID: presentation.libraryTransitionID,
                        title: { track in
                            track.title
                        },
                        isSelected: { track in
                            presentation.selectedTrackID == track.id
                        },
                        isActivated: { track in
                            presentation.activatedTrackID == track.id
                        },
                        onSelect: { track in
                            presentation.selectedTrackID = track.id
                        },
                        onActivate: { track in
                            presentation.selectedTrackID = track.id
                            presentation.activatedTrackID = track.id
                            appController.play(track)
                        }
                        ,
                        contextMenu: { track in
                            trackContextMenu(
                                url: track.filePath,
                                playAction: {
                                    presentation.selectedTrackID = track.id
                                    appController.play(track)
                                }
                            )
                        },
                        scrollTargetID: presentation.quickSearchTargetID
                    )

                }

            } else {

                ContentUnavailableView {
                    Label("No Folder Selected", systemImage: "folder")
                } description: {
                    GlowText("Choose a folder to browse your music.")
                }
            }
        }
        .frame(
            maxWidth: .infinity,
            maxHeight: .infinity,
            alignment: .topLeading
        )
    }
}

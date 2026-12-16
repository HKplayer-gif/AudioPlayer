import SwiftUI

struct SpecificFileSectionView: View {
    @Environment(AppController.self) private var appController
    let presentation: LibraryPresentationState
    let onChooseFile: () -> Void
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

                GlowText("Specific File")
                    .font(.headline)

                Spacer()

                LibraryQuickSearchIndicator(isActive: !presentation.quickSearchController.buffer.isEmpty)

                if appController.browser.fileURL != nil {
                    Button("Clear", role: .destructive) {
                        appController.browser.clear()
                        presentation.selectedTrackID = nil
                        presentation.activatedTrackID = nil
                        presentation.browserTransitionID = UUID()
                    }
                }

                if appController.browser.fileURL != nil {
                    Button {
                        Task { @MainActor in
                            await appController.browser.refresh()
                            presentation.browserTransitionID = UUID()
                        }
                    } label: {
                        Label("Refresh", systemImage: "arrow.clockwise")
                    }
                    .modifier(EnhancedToolbarButtonChrome())
                }

                Button {
                    onChooseFile()
                } label: {
                    Label(
                        "Browse",
                        systemImage: "doc"
                    )
                }
            }
            .padding()

            Divider()

            if let track = appController.browser.track {

                LibraryList(
                    items: [track],
                    transitionID: presentation.browserTransitionID,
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

                        appController.play(track.filePath)
                    }
                    ,
                    contextMenu: { track in
                        trackContextMenu(
                            url: track.filePath,
                            playAction: {
                                presentation.selectedTrackID = track.id
                                appController.play(track.filePath)
                            }
                        )
                    },
                    scrollTargetID: presentation.quickSearchTargetID
                )

            } else {

                ContentUnavailableView {
                    Label(
                        appController.browser.fileURL == nil ? "No File Selected" : "File Unavailable",
                        systemImage: "doc"
                    )
                } description: {
                    GlowText(browserUnavailableDescription)
                }
            }
        }
        .frame(
            maxWidth: .infinity,
            maxHeight: .infinity,
            alignment: .topLeading
        )
    }
    private var browserUnavailableDescription: String {
        guard appController.browser.fileURL != nil else {
            return "Choose an audio file to play it here."
        }
        switch appController.browser.availability {
        case .confirmedMissing:
            return "The saved file path is missing. Keep the reference or explicitly remove it."
        case .temporarilyUnavailable:
            return "The saved file cannot currently be read. Its reference has been preserved."
        case .available:
            return "Choose an audio file to play it here."
        }
    }
}

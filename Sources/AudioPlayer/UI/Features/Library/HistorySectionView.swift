import SwiftUI

struct HistorySectionView: View {
    @Environment(AppController.self) private var appController

    let presentation: LibraryPresentationState
    let onRefresh: () -> Void
    let onPlay: (URL) -> Void
    let onRemoveFromHistory: (URL) -> Void
    let contextMenuBuilder: LibraryTrackContextMenuBuilder

    var body: some View {
        VStack(spacing: 0) {
            header
            Divider()
            historyContent
        }
        .frame(
            maxWidth: .infinity,
            maxHeight: .infinity,
            alignment: .topLeading
        )
    }

    private var header: some View {
        HStack {
            GlowText("History")
                .font(.headline)

            Spacer()

            LibraryQuickSearchIndicator(
                isActive: !presentation.quickSearchController.buffer.isEmpty
            )

            SortControl(
                sortOrder: appController.history.sortOrder,
                options: [
                    SortOption(
                        id: History.SortOrder.nameAscending,
                        title: "Name A → Z"
                    ),
                    SortOption(
                        id: History.SortOrder.nameDescending,
                        title: "Name Z → A"
                    ),
                    SortOption(
                        id: History.SortOrder.lastPlayedAscending,
                        title: "Last Played: Oldest → Newest"
                    ),
                    SortOption(
                        id: History.SortOrder.lastPlayedDescending,
                        title: "Last Played: Newest → Oldest"
                    )
                ],
                onSelect: { order in
                    appController.setHistorySortOrder(order)
                    presentation.historyTransitionID = UUID()
                }
            )

            Button(action: onRefresh) {
                Label("Refresh", systemImage: "arrow.clockwise")
            }
            .modifier(EnhancedToolbarButtonChrome())
        }
        .padding()
    }

    @ViewBuilder
    private var historyContent: some View {
        if presentation.isRefreshingHistory {
            Color.clear
        } else if appController.history.sortedRecords.isEmpty {
            ContentUnavailableView {
                Label("No History", systemImage: "clock")
            } description: {
                GlowText("Played tracks will appear here.")
            }
        } else {
            historyList
        }
    }

    private var historyList: some View {
        LibraryList(
            items: appController.history.sortedRecords,
            transitionID: presentation.historyTransitionID,
            title: { record in
                record.url.deletingPathExtension().lastPathComponent
            },
            isSelected: { record in
                presentation.selectedHistoryID == record.id
            },
            isActivated: { record in
                presentation.activatedHistoryID == record.id
            },
            onSelect: { record in
                presentation.selectedHistoryID = record.id
            },
            onActivate: { record in
                presentation.selectedHistoryID = record.id
                presentation.activatedHistoryID = record.id
                onPlay(record.url)
            },
            contextMenu: { record in
                contextMenu(for: record)
            },
            scrollTargetID: presentation.quickSearchTargetID
        )
    }

    private func contextMenu(for record: HistoryRecord) -> AnyView {
        contextMenuBuilder(
            record.url,
            {
                presentation.selectedHistoryID = record.id
                onPlay(record.url)
            },
            {
                onRemoveFromHistory(record.url)
            }
        )
    }
}

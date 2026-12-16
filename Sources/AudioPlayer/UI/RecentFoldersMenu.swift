import SwiftUI

struct RecentFoldersMenu: View {

    let entries: [SelectedFolderHistory.Entry]
    let selectedURL: URL?
    let onSelect: (URL) -> Void
    let onChooseFolder: () -> Void
    let onPin: (URL) -> Void
    let onUnpin: (URL) -> Void
    let onDelete: (URL) -> Void

    private let maximumVisibleSlots = 4

    var body: some View {

        VStack(spacing: 4) {

            ForEach(
                0..<maximumVisibleSlots,
                id: \.self
            ) { index in

                if index < entries.count {

                    RecentFolderRow(
                        entry: entries[index],
                        isSelected:
                            selectedURL == entries[index].url,
                        onSelect: onSelect,
                        onPin: onPin,
                        onUnpin: onUnpin,
                        onDelete: onDelete
                    )

                } else {

                    ChooseFolderRow(
                        onChooseFolder: onChooseFolder
                    )
                }
            }
        }
        .padding(8)
        .frame(width: 280)
    }
}

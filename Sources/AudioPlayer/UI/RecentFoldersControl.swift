import SwiftUI

struct RecentFoldersControl: View {
    let entries: [SelectedFolderHistory.Entry]
    let selectedURL: URL?
    let onSelect: (URL) -> Void
    let onChooseFolder: () -> Void
    let onPin: (URL) -> Void
    let onUnpin: (URL) -> Void
    let onDelete: (URL) -> Void

    @State private var isPresented = false

    private let maximumVisibleSlots = 4

    var body: some View {
        Button {
            isPresented.toggle()
        } label: {
            Label(
                "Recent Folders",
                systemImage: "clock.arrow.circlepath"
            )
        }
        .modifier(EnhancedToolbarButtonChrome())
        .popover(
            isPresented: $isPresented,
            arrowEdge: .bottom
        ) {
            RecentFoldersMenu(
                entries: Array(entries.prefix(maximumVisibleSlots)),
                selectedURL: selectedURL,
                onSelect: { url in
                    onSelect(url)
                    isPresented = false
                },
                onChooseFolder: {
                    isPresented = false
                    onChooseFolder()
                },
                onPin: { url in
                    onPin(url)
                    isPresented = false
                },
                onUnpin: { url in
                    onUnpin(url)
                    isPresented = false
                },
                onDelete: { url in
                    onDelete(url)
                    isPresented = false
                }
            )
        }
    }
}

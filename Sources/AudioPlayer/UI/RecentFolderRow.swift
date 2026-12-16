import SwiftUI

struct RecentFolderRow: View {

    let entry: SelectedFolderHistory.Entry
    let isSelected: Bool
    let onSelect: (URL) -> Void
    let onPin: (URL) -> Void
    let onUnpin: (URL) -> Void
    let onDelete: (URL) -> Void

    @State private var isHovered = false

    private var backgroundOpacity: Double {

        if isSelected {
            return 0.50
        }

        if isHovered {
            return 0.25
        }

        return 0.0
    }

    var body: some View {

        Button {

            onSelect(entry.url)

        } label: {

            HStack(spacing: 8) {

                Image(systemName: "folder")

                GlowText(entry.url.lastPathComponent)
                    .lineLimit(1)
                    .truncationMode(.tail)

                Spacer()

                if entry.isPinned {
                    Image(systemName: "pin.fill")
                        .foregroundStyle(.secondary)
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 7)
            .frame(
                maxWidth: .infinity,
                alignment: .leading
            )
            .background {

                RoundedRectangle(cornerRadius: 6)
                    .fill(
                        Color.secondary.opacity(
                            backgroundOpacity
                        )
                    )
            }
            .contentShape(
                RoundedRectangle(cornerRadius: 6)
            )
        }
        .buttonStyle(.plain)
        .contextMenu {
            if entry.isPinned {
                Button("Unpin") {
                    onUnpin(entry.url)
                }
            } else {
                Button("Pin") {
                    onPin(entry.url)
                }
            }

            Divider()

            Button(
                "Delete",
                role: .destructive
            ) {
                onDelete(entry.url)
            }
        }
        .onHover { hovering in
            isHovered = hovering
        }
    }
}

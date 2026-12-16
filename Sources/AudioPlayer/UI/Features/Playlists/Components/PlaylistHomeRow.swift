import SwiftUI

struct PlaylistHomeRow: View {

    let playlist: Playlist
    let isSelected: Bool
    let onSelect: () -> Void
    let onActivate: () -> Void

    @State private var isHovered = false
    @Environment(\.visualStyleContext) private var visualStyle

    var body: some View {

        HStack(spacing: 12) {

            Image(systemName: "music.note.list")
                .font(.title3)
                .foregroundStyle(.secondary)
                .frame(width: 28)

            VStack(
                alignment: .leading,
                spacing: 3
            ) {

                ShinyTextLabel(
                    text: playlist.name,
                    isHovered: isHovered
                )

                GlowText(
                    "\(playlist.items.count) "
                    + (playlist.items.count == 1
                        ? "song"
                        : "songs")
                )
                .font(.caption)
                .foregroundStyle(.secondary)
            }

            Spacer()
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 12)
        .frame(
            maxWidth: .infinity,
            alignment: .leading
        )
        .contentShape(Rectangle())
        .background {
            RoundedRectangle(cornerRadius: 6)
                .fill(backgroundColor)
                .padding(.horizontal, 6)
                .padding(.vertical, 2)
        }
        .overlay {
            MouseInputHandler { event in

                switch event {

                case .leftClick:
                    onSelect()

                case .leftDoubleClick:
                    onActivate()

                case .rightClick:
                    break
                }
            }
        }
        .onHover { hovering in
            isHovered = hovering
        }
        .onChange(of: visualStyle.usesEnhancedAppearance) { _, _ in
            isHovered = false
        }
    }

    private var backgroundColor: Color {

        if visualStyle.usesEnhancedAppearance {
            if isSelected {
                return EnhancedPalette.hover(themeHex: visualStyle.theme.themeColorHex)
            }
            if isHovered {
                return EnhancedPalette.raised(themeHex: visualStyle.theme.themeColorHex)
            }
            return Color.clear
        }

        if isSelected {
            return Color.secondary.opacity(0.30)
        }

        if isHovered {
            return Color.secondary.opacity(0.15)
        }

        return Color.clear
    }
}

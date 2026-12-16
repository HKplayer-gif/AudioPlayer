import SwiftUI

struct PlaybackModeControl: View {

    @Environment(\.visualStyleContext) private var visualStyle
    let playbackMode: PlaybackMode
    let onSelect: (PlaybackMode) -> Void

    @State private var isPresented = false

    private let options: [(PlaybackMode, String)] = [
        (.single, "Single Track"),
        (.repeatOne, "Repeat Track"),
        (.list, "Single List"),
        (.repeatList, "Repeat List")
    ]

    var body: some View {

        Button {
            isPresented.toggle()
        } label: {
            HStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.system(size: 14, weight: .regular))
                    .frame(width: 17, height: 17)
                Text(title)
                    .font(.body)
                    .lineLimit(1)
            }
            .frame(width: 130)
        }
        .modifier(EnhancedToolbarButtonChrome(nativeBordered: true))
        .popover(
            isPresented: $isPresented,
            arrowEdge: .bottom
        ) {
            VStack(spacing: 4) {
                ForEach(options, id: \.0) { option in
                    optionRow(
                        title: option.1,
                        mode: option.0
                    )
                }
            }
            .padding(8)
            .frame(width: 220)
            .background(popoverSurfaceColor, in: RoundedRectangle(cornerRadius: 10))
        }
    }

    private var popoverSurfaceColor: Color {
        visualStyle.usesEnhancedAppearance
            ? EnhancedPalette.panel(themeHex: visualStyle.theme.themeColorHex)
            : Color(nsColor: .controlBackgroundColor)
    }

    private func optionRow(
        title: String,
        mode: PlaybackMode
    ) -> some View {
        PlaybackModeOptionRow(
            title: title,
            mode: mode,
            playbackMode: playbackMode,
            onSelect: { selectedMode in
                onSelect(selectedMode)
                isPresented = false
            }
        )
    }

    private var title: String {
        switch playbackMode {
        case .single:
            return "Single Track"
        case .repeatOne:
            return "Repeat Track"
        case .list:
            return "Single List"
        case .repeatList:
            return "Repeat List"
        }
    }

    private var icon: String {
        switch playbackMode {
        case .single:
            return "play"
        case .repeatOne:
            return "repeat.1"
        case .list:
            return "list.number"
        case .repeatList:
            return "repeat"
        }
    }
}

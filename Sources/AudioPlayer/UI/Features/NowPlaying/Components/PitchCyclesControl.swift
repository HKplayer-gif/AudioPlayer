import SwiftUI

struct PitchCyclesControl: View {

    @Environment(\.visualStyleContext) private var visualStyle
    let isEnabled: Bool
    let onSelect: (Bool) -> Void

    @State private var isPresented = false

    private let options: [(Bool, String)] = [
        (true, "Pitch Cycles On"),
        (false, "Pitch Cycles Off")
    ]

    var body: some View {

        Button {
            isPresented.toggle()
        } label: {
            HStack(spacing: 6) {
                Image(systemName: "arrow.triangle.2.circlepath")
                    .font(.system(size: 14, weight: .regular))
                    .frame(width: 17, height: 17)
                Text(title)
                    .font(.body)
                    .lineLimit(1)
            }
            .frame(width: 130)
        }
        .modifier(EnhancedToolbarButtonChrome(nativeBordered: true))
        .frame(width: 130)
        .popover(
            isPresented: $isPresented,
            arrowEdge: .bottom
        ) {
            VStack(spacing: 4) {
                ForEach(options, id: \.0) { option in
                    optionRow(
                        title: option.1,
                        enabled: option.0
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
        enabled: Bool
    ) -> some View {
        PitchCyclesOptionRow(
            title: title,
            enabled: enabled,
            isEnabled: isEnabled,
            onSelect: { selected in
                onSelect(selected)
                isPresented = false
            }
        )
    }

    private var title: String {
        isEnabled
            ? "Pitch Cycles On"
            : "Pitch Cycles Off"
    }
}

import SwiftUI

struct PlaybackContextWindow: View {

    @Environment(AppController.self) private var appController
    @Environment(\.visualStyleContext) private var visualStyle

    let queue: PlaybackQueue
    let currentIndex: Int
    let visualCenter: Double
    let rowHeight: CGFloat
    let visibleRows: Int
    let onDoubleClick: (Int) -> Void

    @State private var selectedIndex: Int?
    @State private var activatedIndex: Int?

    private var displayedIndices: [Int] {
        guard !queue.urls.isEmpty else {
            return []
        }

        let radius = visibleRows / 2
        let centerIndex = Int(visualCenter.rounded())
        let lower = max(0, centerIndex - radius)
        let upper = min(queue.urls.count - 1, centerIndex + radius)

        guard lower <= upper else {
            return []
        }

        return Array(lower...upper)
    }

    var body: some View {
        ZStack {
            ForEach(displayedIndices, id: \.self) { index in
                PlaybackContextRow(
                    title: title(for: queue.urls[index]),
                    index: index,
                    visualCenter: visualCenter,
                    rowHeight: rowHeight,
                    isSelected: selectedIndex == index,
                    isActivated: activatedIndex == index,
                    onSelect: {
                        selectedIndex = index
                    },
                    onDoubleClick: {
                        selectedIndex = index
                        activatedIndex = index
                        onDoubleClick(index)
                    }
                )
                .offset(
                    y: (Double(index) - visualCenter) * rowHeight
                )
            }
        }
        .frame(height: rowHeight * CGFloat(visibleRows))
        .frame(maxWidth: .infinity)
        .background(contextBackground)
        .clipShape(RoundedRectangle(cornerRadius: 10))
        .overlay {
            edgeFade
        }
        .onAppear {
            activatedIndex = currentIndex
        }
        .onChange(of: currentIndex) { _, newIndex in
            activatedIndex = newIndex
            selectedIndex = nil
        }
    }

    private var contextSurfaceColor: Color {
        visualStyle.usesEnhancedAppearance
            ? EnhancedPalette.panel(themeHex: visualStyle.theme.themeColorHex)
            : Color(nsColor: .controlBackgroundColor)
    }

    private var contextBackground: some View {
        RoundedRectangle(cornerRadius: 10)
            .fill(contextSurfaceColor)
            .overlay {
                if !visualStyle.usesEnhancedAppearance {
                    RoundedRectangle(cornerRadius: 10)
                        .stroke(Color.primary.opacity(0.12), lineWidth: 1)
                }
            }
    }

    private var edgeFade: some View {
        VStack(spacing: 0) {
            LinearGradient(
                colors: [
                    contextSurfaceColor,
                    Color.clear
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .frame(height: rowHeight * 0.9)

            Spacer()

            LinearGradient(
                colors: [
                    Color.clear,
                    contextSurfaceColor
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .frame(height: rowHeight * 0.9)
        }
        .allowsHitTesting(false)
    }

    private func title(for url: URL) -> String {
        if let track = appController.library.tracks.first(
            where: { $0.filePath == url }
        ) {
            return track.title.isEmpty
                ? url.deletingPathExtension().lastPathComponent
                : track.title
        }

        return url.deletingPathExtension().lastPathComponent
    }
}

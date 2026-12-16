import SwiftUI

struct PlaybackContextRow: View {

    let title: String
    let index: Int
    let visualCenter: Double
    let rowHeight: CGFloat
    let isSelected: Bool
    let isActivated: Bool
    let onSelect: () -> Void
    let onDoubleClick: () -> Void

    @State private var isHovered = false
    @Environment(\.visualStyleContext) private var visualStyle

    private var distance: Double {
        abs(Double(index) - visualCenter)
    }

    private var isCurrent: Bool {
        distance < 0.01
    }

    var body: some View {
        HStack(spacing: 8) {
            GlowText("◀")
                .font(.system(size: 9, weight: .semibold))
                .foregroundStyle(markerOpacity)
                .frame(width: 16)
                .rotationEffect(.degrees(isActivated ? 180 : 0))
                .animation(.easeInOut(duration: 0.22), value: isActivated)

            GlowText(title)
                .font(
                    .system(
                        size: fontSize,
                        weight: isCurrent ? .semibold : .regular
                    )
                )
                .foregroundStyle(
                    .primary.opacity(opacity)
                )
                .lineLimit(1)
                .truncationMode(.tail)
                .frame(maxWidth: .infinity)

            GlowText("▶")
                .font(.system(size: 9, weight: .semibold))
                .foregroundStyle(markerOpacity)
                .frame(width: 16)
                .rotationEffect(.degrees(isActivated ? -180 : 0))
                .animation(.easeInOut(duration: 0.22), value: isActivated)
        }
        .padding(.horizontal, 4)
        .frame(height: rowHeight)
        .background {
            RoundedRectangle(cornerRadius: 6)
                .fill(backgroundColor)
                .shadow(
                    color: isActivated ? .black.opacity(0.24) : .clear,
                    radius: isActivated ? 6 : 0,
                    x: 0,
                    y: 1
                )
                .padding(.horizontal, 6)
        }
        .contentShape(Rectangle())
        .overlay {
            MouseInputHandler { event in
                switch event {
                case .leftClick(isShiftPressed: _):
                    onSelect()
                case .leftDoubleClick(isShiftPressed: _):
                    onDoubleClick()
                case .rightClick:
                    break
                }
            }
        }
        .onHover { hovering in
            isHovered = hovering
        }
        .blur(radius: distance > 2.0 ? 0.6 : 0)
        .onChange(of: visualStyle.usesEnhancedAppearance) { _, _ in
            isHovered = false
        }
    }

    private var backgroundColor: Color {
        if visualStyle.usesEnhancedAppearance {
            if isActivated || isSelected {
                return EnhancedPalette.hover(themeHex: visualStyle.theme.themeColorHex)
            }
            if isHovered {
                return EnhancedPalette.raised(themeHex: visualStyle.theme.themeColorHex)
            }
            return Color.clear
        }

        if isActivated {
            return Color.secondary.opacity(0.50)
        }

        if isSelected {
            return Color.secondary.opacity(0.30)
        }

        if isHovered {
            return Color.secondary.opacity(0.15)
        }

        return Color.clear
    }

    private var markerOpacity: Color {
        if isActivated {
            return .primary.opacity(0.95)
        }

        if isSelected {
            return .secondary.opacity(0.72)
        }

        if distance < 1.5 {
            return .secondary.opacity(0.55)
        }

        return .secondary.opacity(0.38)
    }

    private var fontSize: CGFloat {
        if distance < 0.5 {
            return 16
        }

        if distance < 1.5 {
            return 14
        }

        return 12
    }

    private var opacity: Double {
        if distance < 0.5 {
            return 1.0
        }

        if distance < 1.5 {
            return 0.72
        }

        return 0.45
    }
}

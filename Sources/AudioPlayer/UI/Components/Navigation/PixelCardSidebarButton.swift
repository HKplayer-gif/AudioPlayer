import SwiftUI

struct PixelCardSidebarButton: View {
    let title: String
    let systemImage: String
    let isSelected: Bool
    let selectedIndex: Int
    let index: Int
    let onSelect: () -> Void

    @Environment(\.visualStyleContext) private var visualStyle
    @State private var hoverLocation: CGPoint?
    @State private var isHovered = false

    var body: some View {
        ZStack {
            Button(action: onSelect) {
                HStack(spacing: 10) {
                    Image(systemName: systemImage)
                        .font(.system(size: 15, weight: .medium))
                        .frame(width: 19)
                    Text(title)
                        .modifier(EnhancedTextGlow())
                        .font(.system(size: 13, weight: isSelected ? .semibold : .medium))
                    Spacer(minLength: 0)
                }
                .foregroundStyle(.white.opacity(isSelected ? 1 : 0.88))
                .padding(.horizontal, 12)
                .frame(maxWidth: .infinity)
                .frame(height: 40)
                .background {
                    ZStack {
                        if visualStyle.usesLiquidGlass {
                            FrostedGlassBackground()
                                .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
                        }
                        RoundedRectangle(cornerRadius: 9, style: .continuous)
                            .fill(isSelected ? Color.white.opacity(0.14) : Color.white.opacity(isHovered ? 0.055 : 0.015))
                        if visualStyle.usesEnhancedAppearance {
                            Canvas { context, size in
                                guard let hoverLocation else { return }
                                let cell: CGFloat = 7
                                let columns = Int(ceil(size.width / cell))
                                let rows = Int(ceil(size.height / cell))
                                for row in 0..<rows {
                                    for column in 0..<columns {
                                        let rect = CGRect(x: CGFloat(column) * cell + 1,
                                                          y: CGFloat(row) * cell + 1,
                                                          width: cell - 2,
                                                          height: cell - 2)
                                        let distance = hypot(rect.midX - hoverLocation.x, rect.midY - hoverLocation.y)
                                        let power = max(0, 1 - distance / 54)
                                        guard power > 0.025 else { continue }
                                        context.fill(Path(roundedRect: rect, cornerRadius: 1),
                                                     with: .color(Color.white.opacity(0.24 * power * power)))
                                    }
                                }
                            }
                            .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
                        }
                    }
                }
                .overlay {
                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                        .strokeBorder(Color.white.opacity(isSelected ? 0.22 : (isHovered ? 0.13 : 0)), lineWidth: 0.75)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(title)
            .accessibilityAddTraits(isSelected ? .isSelected : [])
            .scaleEffect(isSelected ? 1.045 : (isHovered ? 1.012 : 1))
            .offset(y: isSelected ? 0 : (index < selectedIndex ? -1.5 : (index > selectedIndex ? 1.5 : 0)))
            .animation(.spring(response: 0.42, dampingFraction: 0.62), value: isSelected)
        }
        // Keep hover tracking on a fixed, full-row surface. The visual button may
        // scale/offset, but its hit-test and hover boundary must not move with it.
        .frame(maxWidth: .infinity)
        .frame(height: 40)
        .contentShape(Rectangle())
        .onContinuousHover { phase in
            switch phase {
            case .active(let point):
                hoverLocation = point
                isHovered = true
            case .ended:
                hoverLocation = nil
                isHovered = false
            }
        }
    }
}

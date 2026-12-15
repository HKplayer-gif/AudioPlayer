import SwiftUI

struct LibraryRow: View {

    let title: String

    let isSelected: Bool
    let isActivated: Bool

    let isInteractionEnabled: Bool

       let allowsDoubleClick: Bool
 let showsSelectionIndicator: Bool
    let onSelect: (Bool) -> Void
    let onContextMenu: () -> Void

    let onActivate: () -> Void

    @State private var isHovered = false
    @Environment(AppController.self) private var appController
    private var appControllerAnimationEnabled: Bool { appController.isEnhancedAnimationEnabled }

    init(
        title: String,
        isSelected: Bool,
        isActivated: Bool,
        isInteractionEnabled: Bool,
                allowsDoubleClick: Bool = true,
        showsSelectionIndicator: Bool = false,
        onSelect: @escaping (Bool) -> Void,
        onContextMenu: @escaping () -> Void = {},
        onActivate: @escaping () -> Void
    ) {
        self.title = title
        self.isSelected = isSelected
        self.isActivated = isActivated
        self.isInteractionEnabled = isInteractionEnabled
                self.allowsDoubleClick = allowsDoubleClick
        self.showsSelectionIndicator = showsSelectionIndicator
        self.onSelect = onSelect
        self.onContextMenu = onContextMenu
        self.onActivate = onActivate
    }

    var body: some View {

        HStack(spacing: 12) {

            if showsSelectionIndicator {
                Image(
                    systemName:
                        isSelected
                        ? "checkmark.circle.fill"
                        : "circle"
                )
                .foregroundStyle(
                    isSelected
                    ? .primary
                    : .secondary
                )
                .font(.title3)
            }
            Image(systemName: "waveform")
                .font(.title3)
                .foregroundStyle(.secondary)
                .frame(width: 24)

            ShinyTextLabel(
                text: title,
                isHovered: isHovered
            )

            Spacer()
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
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

            if isInteractionEnabled {

                MouseInputHandler { event in

                    switch event {

                    case .leftClick(
                        isShiftPressed: let isShiftPressed
                    ):
                        onSelect(isShiftPressed)

                    case .rightClick:
                        onContextMenu()

                    case .leftDoubleClick(
                        isShiftPressed: _
                    ):
                        if allowsDoubleClick {
                            onActivate()
                        } else {
                            onSelect(false)
                        }
                    }
                }
            }
        }
        .overlay {
            if appControllerAnimationEnabled && isHovered {
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .strokeBorder(EnhancedPalette.edgeGlow.opacity(0.78), lineWidth: 0.75)
                    .shadow(color: EnhancedPalette.edgeGlow.opacity(0.34), radius: 4)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .allowsHitTesting(false)
            }
        }
        .onHover { hovering in

            guard isInteractionEnabled else {
                isHovered = false
                return
            }

            isHovered = hovering
        }
    }

    private var backgroundColor: Color {
        if appController.isEnhancedAnimationEnabled {
            if isActivated || isSelected {
                return EnhancedPalette.hover(themeHex: appController.settings.animationThemeColorHex)
            }
            if isHovered {
                return EnhancedPalette.raised(themeHex: appController.settings.animationThemeColorHex)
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
}

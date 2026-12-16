import SwiftUI

struct JellyRadioOption<Value: Hashable>: Identifiable {
    let value: Value
    let title: String
    var id: Value { value }
}

struct JellyRadioBar<Value: Hashable>: View {
    let options: [JellyRadioOption<Value>]
    let selection: Value
    let isEnabled: Bool
    let onSelect: (Value) -> Void

    @Environment(\.visualStyleContext) private var visualStyle

    private var selectedIndex: Int { options.firstIndex(where: { $0.value == selection }) ?? 0 }

    var body: some View {
        HStack(spacing: 7) {
            ForEach(Array(options.enumerated()), id: \.element.id) { index, option in
                Button {
                    onSelect(option.value)
                } label: {
                    Text(option.title)
                        .modifier(EnhancedTextGlow())
                        .font(.system(size: 12.5, weight: option.value == selection ? .semibold : .medium))
                        .foregroundStyle(option.value == selection ? Color.black : Color.white.opacity(0.9))
                        .lineLimit(1)
                        .frame(maxWidth: .infinity)
                        .frame(height: 30)
                        .background {
                            Capsule(style: .continuous)
                                .fill(option.value == selection ? Color.white : Color.white.opacity(0.065))
                        }
                        .overlay {
                            Capsule(style: .continuous)
                                .strokeBorder(Color.white.opacity(option.value == selection ? 0.85 : 0.10), lineWidth: 0.7)
                        }
                }
                .buttonStyle(.plain)
                .accessibilityLabel(option.title)
                .accessibilityAddTraits(option.value == selection ? .isSelected : [])
                .scaleEffect(option.value == selection ? 1.075 : 0.965)
                .offset(x: index < selectedIndex ? -2.5 : (index > selectedIndex ? 2.5 : 0))
                .animation(.spring(response: 0.44, dampingFraction: 0.58), value: selection)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background {
            if isEnabled && visualStyle.usesLiquidGlass {
                FrostedGlassBackground()
                    .clipShape(Capsule(style: .continuous))
            } else {
                Capsule(style: .continuous)
                    .fill(Color.white.opacity(0.035))
            }
        }
        .overlay {
            Capsule(style: .continuous)
                .strokeBorder(Color.white.opacity(0.15), lineWidth: 0.75)
        }
    }
}

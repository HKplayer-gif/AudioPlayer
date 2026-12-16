import SwiftUI

struct EnhancedCheckboxToggleStyle: ToggleStyle {
    @Environment(\.visualStyleContext) private var visualStyle

    func makeBody(configuration: Configuration) -> some View {
        if visualStyle.usesEnhancedAppearance {
            Button {
                withAnimation(.easeInOut(duration: 0.18)) {
                    configuration.isOn.toggle()
                }
            } label: {
                HStack(spacing: 8) {
                    configuration.label
                    RoundedRectangle(cornerRadius: 4, style: .continuous)
                        .fill(configuration.isOn ? Color.white : Color(rgbHex: 0x777777))
                        .overlay {
                            RoundedRectangle(cornerRadius: 4, style: .continuous)
                                .strokeBorder(
                                    configuration.isOn ? Color.white : Color(rgbHex: 0x777777),
                                    lineWidth: 1.15
                                )
                        }
                        .overlay {
                            RoundedRectangle(cornerRadius: 3.2, style: .continuous)
                                .fill(Color.black)
                                .padding(1.8)
                        }
                        .frame(width: 18, height: 18)
                        .shadow(color: .white.opacity(0.12), radius: 2)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityRepresentation {
                Toggle(
                    isOn: Binding(
                        get: { configuration.isOn },
                        set: { configuration.isOn = $0 }
                    )
                ) {
                    configuration.label
                }
                .toggleStyle(.switch)
            }
        } else {
            // Preserve the platform's default Native toggle appearance.
            DefaultToggleStyle().makeBody(configuration: configuration)
        }
    }
}

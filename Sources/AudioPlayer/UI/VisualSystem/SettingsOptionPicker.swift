import SwiftUI

struct SettingsPickerOption<Value: Hashable>: Identifiable {
    let value: Value
    let title: String
    var id: Value { value }
}

struct SettingsOptionPicker<Value: Hashable>: View {
    @Environment(\.visualStyleContext) private var visualStyle
    @Binding var selection: Value
    let options: [SettingsPickerOption<Value>]

    @State private var isPresented = false
    @State private var isHovered = false

    private var selectedOption: SettingsPickerOption<Value>? {
        options.first(where: { $0.value == selection })
    }

    var body: some View {
        Group {
            if visualStyle.usesEnhancedAppearance {
                Button {
                    isPresented.toggle()
                } label: {
                    HStack(spacing: 8) {
                        GlowText(selectedOption?.title ?? "—")
                            .lineLimit(1)
                        Spacer(minLength: 0)
                        Image(systemName: "chevron.down")
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundStyle(.white.opacity(0.9))
                    }
                    .padding(.horizontal, 9)
                    .padding(.vertical, 6)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.black, in: RoundedRectangle(cornerRadius: 6))
                    .overlay {
                        RoundedRectangle(cornerRadius: 6)
                            .strokeBorder(Color.white.opacity(0.84), lineWidth: 0.8)
                    }
                    .shadow(
                        color: Color(rgbHex: visualStyle.theme.glowColorHex)
                            .opacity(isHovered ? 0.32 : 0.17),
                        radius: isHovered ? 5 : 2.5
                    )
                }
                .buttonStyle(.plain)
                .onHover { isHovered = $0 }
                .popover(isPresented: $isPresented, arrowEdge: .bottom) {
                    VStack(spacing: 5) {
                        ForEach(options) { option in
                            Button {
                                selection = option.value
                                isPresented = false
                            } label: {
                                HStack(spacing: 8) {
                                    GlowText(option.title)
                                    Spacer(minLength: 0)
                                    if option.value == selection {
                                        Image(systemName: "checkmark")
                                            .font(.system(size: 11, weight: .semibold))
                                            .foregroundStyle(.white)
                                    }
                                }
                                .padding(.horizontal, 10)
                                .padding(.vertical, 7)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(Color.black, in: RoundedRectangle(cornerRadius: 5))
                                .overlay {
                                    RoundedRectangle(cornerRadius: 5)
                                        .strokeBorder(Color.white.opacity(0.82), lineWidth: 0.75)
                                }
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(8)
                    .frame(minWidth: 160)
                    .background(Color.black)
                    .overlay {
                        RoundedRectangle(cornerRadius: 8)
                            .strokeBorder(Color.white.opacity(0.9), lineWidth: 0.9)
                    }
                    .shadow(
                        color: Color(rgbHex: visualStyle.theme.glowColorHex).opacity(0.28),
                        radius: 7
                    )
                    .onDisappear { isHovered = false }
                }
            } else {
                Picker("", selection: $selection) {
                    ForEach(options) { option in
                        Text(option.title).tag(option.value)
                    }
                }
                .labelsHidden()
            }
        }
        .onChange(of: visualStyle.usesEnhancedAppearance) { _, _ in
            isPresented = false
            isHovered = false
        }
    }
}

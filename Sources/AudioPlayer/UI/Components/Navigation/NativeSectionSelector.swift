import SwiftUI

struct NativeSectionOption<Value: Hashable>: Identifiable {
    let value: Value
    let title: String

    var id: Value { value }
}

/// The original 26.12.13 section selector treatment, kept separate from
/// the Enhanced JellyRadioBar so Native mode retains its own interaction.
struct NativeSectionSelector<Value: Hashable>: View {
    let options: [NativeSectionOption<Value>]
    let selection: Value
    let onSelect: (Value) -> Void

    @State private var hoveredValue: Value?

    var body: some View {
        HStack(spacing: 0) {
            ForEach(options) { option in
                Button {
                    onSelect(option.value)
                } label: {
                    Text(option.title)
                        .frame(maxWidth: .infinity)
                        .frame(height: 28)
                        .background(
                            RoundedRectangle(cornerRadius: 6)
                                .fill(
                                    Color.primary.opacity(
                                        selection == option.value
                                            ? 0.26
                                            : hoveredValue == option.value
                                                ? 0.14
                                                : 0.07
                                    )
                                )
                        )
                        .contentShape(RoundedRectangle(cornerRadius: 6))
                }
                .buttonStyle(.plain)
                .onHover { hovering in
                    hoveredValue = hovering ? option.value : nil
                }
                .frame(maxWidth: .infinity)
                .frame(height: 28)
            }
        }
        .padding()
    }
}

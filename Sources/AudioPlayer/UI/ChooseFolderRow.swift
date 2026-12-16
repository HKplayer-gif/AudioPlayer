import SwiftUI

struct ChooseFolderRow: View {

    let onChooseFolder: () -> Void

    @State private var isHovered = false

    private var backgroundOpacity: Double {

        if isHovered {
            return 0.25
        }

        return 0.0
    }

    var body: some View {

        Button {

            onChooseFolder()

        } label: {

            HStack(spacing: 8) {

                Image(systemName: "folder")

                GlowText("Choose Folder")

                Spacer()
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 7)
            .frame(
                maxWidth: .infinity,
                alignment: .leading
            )
            .background {

                RoundedRectangle(cornerRadius: 6)
                    .fill(
                        Color.secondary.opacity(
                            backgroundOpacity
                        )
                    )
            }
            .contentShape(
                RoundedRectangle(cornerRadius: 6)
            )
        }
        .buttonStyle(.plain)
        .onHover { hovering in
            isHovered = hovering
        }
    }
}
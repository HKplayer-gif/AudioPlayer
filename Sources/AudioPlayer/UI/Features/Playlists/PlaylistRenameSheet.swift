import SwiftUI

struct PlaylistRenameSheet: View {
    @Binding var name: String
    let onConfirm: () -> Void
    let onCancel: () -> Void

    @FocusState private var renameFieldFocused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            GlowText("Rename Playlist")
                .font(.headline)

            TextField("Playlist Name", text: $name)
                .focused($renameFieldFocused)
                .onSubmit(confirmIfValid)

            HStack {
                Spacer()
                Button("Cancel", action: onCancel)
                Button("Confirm", action: confirmIfValid)
            }
        }
        .padding(20)
        .frame(width: 380)
        .onAppear {
            DispatchQueue.main.async {
                renameFieldFocused = true
            }

            DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                renameFieldFocused = true
            }
        }
    }

    private func confirmIfValid() {
        guard !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            return
        }
        onConfirm()
    }
}

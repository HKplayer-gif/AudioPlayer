import SwiftUI

struct SettingsUserDataSection: View {
    @Environment(AppController.self) private var appController
    @Binding var draft: SettingsState
    @State private var showDeleteAllUserDataAlert = false

    var body: some View {
        VStack(
            alignment: .leading,
            spacing: 10
        ) {
            GlowText("User Data")
                .font(.headline)

            GlowText(
                "Permanently removes saved playback state, library data, history, playlists, recent folders, pitch cycles, and user settings."
            )
            .foregroundStyle(.secondary)

            Button("Delete All User Data", role: .destructive) {
                showDeleteAllUserDataAlert = true
            }
            .modifier(EnhancedDestructiveButtonChrome())
            .offset(y: 2)
        }
        .frame(
            maxWidth: .infinity,
            alignment: .leading
        )
        .alert(
            "Delete All User Data?",
            isPresented: $showDeleteAllUserDataAlert
        ) {
            Button("Delete All", role: .destructive) {
                appController.deleteAllUserData()
                draft = appController.settings
            }

            Button("Cancel", role: .cancel) {
            }
        } message: {
            GlowText(
                "This will permanently remove all saved user data and restore Audio Player to its default state."
            )
        }
    }
}

import SwiftUI

struct SettingsPlaylistSection: View {
    @Environment(\.visualStyleContext) private var visualStyle
    @Environment(AppController.self) private var appController
    @Binding var draft: SettingsState
    @State private var showDeletePlaylistsAlert = false

    var body: some View {
        VStack(
            alignment: .leading,
            spacing: visualStyle.usesEnhancedAppearance ? 0 : 10
        ) {
            GlowText("Playlists")
                .font(.headline)

            HStack {
                GlowText("Allow Duplicate Tracks in Same Playlist")
                Spacer()
                Toggle(
                    "",
                    isOn: $draft.allowDuplicatePlaylistItems
                )
                .labelsHidden()
                .frame(width: 160)
            }
            .settingsListRow()

            HStack {
                GlowText("Enable ESC Navigation")
                Spacer()
                Toggle(
                    "",
                    isOn: $draft.playlistEscapeNavigationEnabled
                )
                .labelsHidden()
                .frame(width: 160)
            }
            .settingsListRow()

            Button("Delete All Playlists", role: .destructive) {
                showDeletePlaylistsAlert = true
            }
            .modifier(EnhancedDestructiveButtonChrome())
            .offset(y: 2)
        }
        .frame(
            maxWidth: .infinity,
            alignment: .leading
        )
        .alert(
            "Delete All Playlists?",
            isPresented: $showDeletePlaylistsAlert
        ) {
            Button("Delete All", role: .destructive) {
                appController.playlists.deleteAll()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            GlowText("This will permanently remove all playlists.")
        }
    }
}

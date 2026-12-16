import SwiftUI

struct SettingsCasualSection: View {
    @Environment(\.visualStyleContext) private var visualStyle
    @Environment(AppController.self) private var appController
    @Binding var draft: SettingsState
    @State private var showClearLibraryAlert = false
    @State private var showQuickSearchHelp = false

    var body: some View {
        VStack(
            alignment: .leading,
            spacing: visualStyle.usesEnhancedAppearance ? 0 : 10
        ) {
            GlowText("Casual")
                .font(.headline)

            HStack {
                GlowText("Enable Quick Search")

                Button {
                    showQuickSearchHelp = true
                } label: {
                    Image(systemName: "questionmark.circle")
                }
                .buttonStyle(.plain)
                .popover(isPresented: $showQuickSearchHelp, arrowEdge: .trailing) {
                    quickSearchHelp
                }

                Spacer()

                Toggle(
                    "",
                    isOn: $draft.quickSearchEnabled
                )
                .labelsHidden()
            }
            .settingsListRow()

            HStack {
                GlowText("Case Sensitive")
                Spacer()
                Toggle(
                    "",
                    isOn: $draft.quickSearchCaseSensitive
                )
                .labelsHidden()
            }
            .settingsListRow()

            Button("Delete All Library Data", role: .destructive) {
                showClearLibraryAlert = true
            }
            .modifier(EnhancedDestructiveButtonChrome())
            .offset(y: 2)
        }
        .frame(
            maxWidth: .infinity,
            alignment: .leading
        )
        .alert(
            "Delete All Library Data?",
            isPresented: $showClearLibraryAlert
        ) {
            Button("Delete All", role: .destructive) {
                appController.library.clear()
                appController.history.clear()
                appController.selectedFolder.clearSelection()
                appController.selectedFolder.history.clearAll()
                appController.browser.clear()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            GlowText("This will permanently remove the current Library data, Recent Folders, History, and Specific File selection. It will not affect Library settings, playlists, or other settings.")
        }
    }

    private var quickSearchHelp: some View {
        VStack(
            alignment: .leading,
            spacing: 12
        ) {
            GlowText("Quick Search")
                .font(.headline)

            GlowText(
                "Quick Search lets you quickly locate an item in the current Library by typing the beginning of its name."
            )

            GlowText("How to use")
                .font(.subheadline.weight(.semibold))

            GlowText(
                "Enable Quick Search, then type characters while viewing Library. The first matching item is selected and brought into view. Additional characters narrow the match."
            )

            GlowText("Supported characters")
                .font(.subheadline.weight(.semibold))

            GlowText(
                "Quick Search supports uppercase and lowercase English letters, numbers, and common ASCII symbols that can be typed directly from the keyboard, with or without Shift."
            )

            GlowText("Controls")
                .font(.subheadline.weight(.semibold))

            VStack(alignment: .leading, spacing: 6) {
                controlRow("Character", "Add the character to the search.")
                controlRow("Delete", "Remove the last search character.")
                controlRow("Esc", "Clear the entire search.")
            }

            GlowText("Quick Search currently works in Library only. Unsupported or unrecognized characters are ignored without a warning or error.")
                .foregroundStyle(.secondary)
        }
        .padding(16)
        .frame(width: 360)
    }

    private func controlRow(_ key: String, _ description: String) -> some View {
        HStack(alignment: .top, spacing: 8) {
            GlowText(key)
                .frame(width: 64, alignment: .leading)
                .font(.system(.body, design: .monospaced))
            GlowText(description)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

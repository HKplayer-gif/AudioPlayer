import SwiftUI

struct SettingsOthersView: View {

    @Environment(AppController.self) private var appController
    @Environment(\.visualStyleContext) private var visualStyle

    @State private var draft: SettingsState

    init() {
        _draft = State(
            initialValue: .default
        )
    }

    var body: some View {
        VStack(spacing: 0) {
            header

            Divider()

            content
        }
        .frame(
            maxWidth: .infinity,
            maxHeight: .infinity
        )
        .task {
            restoreDraftIfNeeded()
        }
        .onChange(of: draft) { _, newDraft in
            appController.setSettingsHasUnsavedChanges(
                newDraft != appController.settings
            )
        }
        .onChange(of: appController.settings.screenEffectEnabled) { _, enabled in
            draft.screenEffectEnabled = enabled
        }
    }

    // MARK: - Header

    private var header: some View {
        HStack {
            GlowText("Others")
                .font(.headline)

            Spacer()

            Button("Reset") {
                resetDraft()
            }
            .modifier(EnhancedToolbarButtonChrome())

            Button("Cancel") {
                cancelChanges()
            }
            .modifier(EnhancedToolbarButtonChrome())

            Button("Save") {
                saveChanges()
            }
            .modifier(EnhancedToolbarButtonChrome())
        }
        .padding()
        .foregroundStyle(visualStyle.usesEnhancedAppearance ? Color.white : Color.primary)
        .tint(visualStyle.usesEnhancedAppearance ? Color.white : nil)
    }

    // MARK: - Content

    private var content: some View {
        ScrollView {
            SettingsTransitionList(sections: [
                SettingsTransitionSection(id: "keybinds", content: AnyView(SettingsKeybindsSection(draft: $draft))),
                SettingsTransitionSection(id: "animation", content: AnyView(SettingsAnimationSection(draft: $draft))),
                SettingsTransitionSection(id: "bpm-key", content: AnyView(SettingsBPMKeySection(draft: $draft))),
                SettingsTransitionSection(id: "screen-effect", content: AnyView(SettingsScreenEffectSection(draft: $draft))),
                SettingsTransitionSection(id: "accessibility", content: AnyView(SettingsAccessibilitySection())),
                SettingsTransitionSection(id: "user-data", content: AnyView(SettingsUserDataSection(draft: $draft))),
                SettingsTransitionSection(id: "info", content: AnyView(SettingsInfoSection())),
                SettingsTransitionSection(id: "support", content: AnyView(SettingsSupportSection()))
            ])
            .frame(maxWidth: .infinity, alignment: .topLeading)
            .padding()
            .background(GlowLaserScrollViewBridge())
        }
    }

    // MARK: - Actions

    private func restoreDraftIfNeeded() {
        var transaction = Transaction()
        transaction.disablesAnimations = true
        withTransaction(transaction) {
            draft = appController.settings
        }
    }

    private func resetDraft() {
        draft = appController.settingsStore
            .loadDefaultSettings()
    }

    private func cancelChanges() {
        draft = appController.settings
        appController.setSettingsHasUnsavedChanges(false)
    }

    private func saveChanges() {
        appController.saveSettings(draft)
    }
}

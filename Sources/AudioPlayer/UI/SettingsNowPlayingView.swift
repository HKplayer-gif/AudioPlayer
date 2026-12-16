import SwiftUI

struct SettingsNowPlayingView: View {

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

    }

    // MARK: - Header

    private var header: some View {
        HStack {
            GlowText("Now Playing")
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
                SettingsTransitionSection(id: "playback", content: AnyView(SettingsPlaybackSection(draft: $draft))),
                SettingsTransitionSection(id: "adjustment-accuracy", content: AnyView(SettingsAdjustmentAccuracySection(draft: $draft))),
                SettingsTransitionSection(id: "progress", content: AnyView(SettingsProgressSection(draft: $draft))),
                SettingsTransitionSection(id: "playlists", content: AnyView(SettingsPlaylistSection(draft: $draft)))
            ])
            .background(GlowLaserScrollViewBridge())
        }
        .frame(
            maxWidth: .infinity,
            maxHeight: .infinity,
            alignment: .topLeading
        )
        .padding()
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
        let defaults =
            appController.settingsStore
                .loadDefaultSettings()

        draft.playbackProcessingMode =
            defaults.playbackProcessingMode

        draft.playerUI = defaults.playerUI

        draft.audioProcessingAlgorithm =
            defaults.audioProcessingAlgorithm

        draft.trackGap =
            defaults.trackGap

        draft.speedFixEnabled =
            defaults.speedFixEnabled

        draft.progressSaveMode =
            defaults.progressSaveMode

        draft.pitchAdjustmentAccuracy =
            defaults.pitchAdjustmentAccuracy

        draft.speedAdjustmentStep =
            defaults.speedAdjustmentStep

        draft.volumeAdjustmentStep =
            defaults.volumeAdjustmentStep

        draft.allowDuplicatePlaylistItems =
            defaults.allowDuplicatePlaylistItems

        draft.playlistEscapeNavigationEnabled =
            defaults.playlistEscapeNavigationEnabled
    }

    private func cancelChanges() {
        draft.playbackProcessingMode =
            appController.settings.playbackProcessingMode

        draft.playerUI = appController.settings.playerUI

        draft.audioProcessingAlgorithm =
            appController.settings.audioProcessingAlgorithm

        draft.trackGap =
            appController.settings.trackGap

        draft.speedFixEnabled =
            appController.settings.speedFixEnabled

        draft.progressSaveMode =
            appController.settings.progressSaveMode

        draft.pitchAdjustmentAccuracy =
            appController.settings.pitchAdjustmentAccuracy

        draft.speedAdjustmentStep =
            appController.settings.speedAdjustmentStep

        draft.volumeAdjustmentStep =
            appController.settings.volumeAdjustmentStep

        draft.allowDuplicatePlaylistItems =
            appController.settings.allowDuplicatePlaylistItems

        draft.playlistEscapeNavigationEnabled =
            appController.settings.playlistEscapeNavigationEnabled
    }

    private func saveChanges() {
        var settings = appController.settings

        settings.playbackProcessingMode =
            draft.playbackProcessingMode

        settings.playerUI = draft.playerUI

        settings.audioProcessingAlgorithm =
            draft.audioProcessingAlgorithm

        settings.trackGap =
            draft.trackGap

        settings.speedFixEnabled =
            draft.speedFixEnabled

        settings.progressSaveMode =
            draft.progressSaveMode

        settings.pitchAdjustmentAccuracy =
            draft.pitchAdjustmentAccuracy

        settings.speedAdjustmentStep =
            draft.speedAdjustmentStep

        settings.volumeAdjustmentStep =
            draft.volumeAdjustmentStep

        settings.allowDuplicatePlaylistItems =
            draft.allowDuplicatePlaylistItems

        settings.playlistEscapeNavigationEnabled =
            draft.playlistEscapeNavigationEnabled

        appController.saveSettings(settings)
    }
}

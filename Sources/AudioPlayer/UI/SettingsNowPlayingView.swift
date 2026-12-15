import SwiftUI

struct SettingsNowPlayingView: View {

    @Environment(AppController.self) private var appController

    @State private var draft: SettingsState
    @State private var showDeletePlaylistsAlert = false
    @State private var showSpeedFixHelp = false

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
        .alert(
            "Delete All Playlists?",
            isPresented: $showDeletePlaylistsAlert
        ) {
            Button("Delete All", role: .destructive) {
                appController.playlists.deleteAll()
            }

            Button("Cancel", role: .cancel) {
            }
        } message: {
            GlowText(
                "This will permanently remove all playlists."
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
        .foregroundStyle(appController.isEnhancedAnimationEnabled ? Color.white : Color.primary)
        .tint(appController.isEnhancedAnimationEnabled ? Color.white : nil)
    }

    // MARK: - Content

    private var content: some View {
        ScrollView {
            SettingsTransitionList(sections: [
                SettingsTransitionSection(id: "playback", content: AnyView(playbackSection)),
                SettingsTransitionSection(id: "adjustment-accuracy", content: AnyView(adjustmentAccuracySection)),
                SettingsTransitionSection(id: "progress", content: AnyView(progressSection)),
                SettingsTransitionSection(id: "playlists", content: AnyView(playlistSection))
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

    private var playbackSection: some View {
        VStack(
            alignment: .leading,
            spacing: 0
        ) {
            GlowText("Playback")
                .font(.headline)

            HStack {
                GlowText("Player UI")
                Spacer()
                Picker(
                    "",
                    selection: $draft.playerUI
                ) {
                    ForEach(PlayerUIStyle.allCases, id: \.self) { style in
                        GlowText(style.displayName)
                            .tag(style)
                    }
                }
                .labelsHidden()
                .frame(width: 160)
            }
            .settingsListRow()

            HStack {
                GlowText("Playback Processing Mode")
                Spacer()
                Picker(
                    "",
                    selection: $draft.playbackProcessingMode
                ) {
                    GlowText("Native")
                        .tag(
                            PlaybackProcessingMode.native
                        )
                    GlowText("Processed")
                        .tag(
                            PlaybackProcessingMode.processed
                        )
                }
                .labelsHidden()
                .frame(width: 160)
            }
            .settingsListRow()

            HStack {
                GlowText("Processing Algorithm")
                Spacer()
                Picker(
                    "",
                    selection: $draft.audioProcessingAlgorithm
                ) {
                    ForEach(
                        AudioProcessingAlgorithm.allCases,
                        id: \.self
                    ) { algorithm in
                        GlowText(algorithm.displayName)
                            .tag(algorithm)
                    }
                }
                .labelsHidden()
                .frame(width: 160)
            }
            .settingsListRow()

            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 6) {
                        GlowText("Enable Speed Fix")

                        Button {
                            showSpeedFixHelp = true
                        } label: {
                            Image(systemName: "questionmark.circle")
                        }
                        .buttonStyle(.plain)
                        .popover(
                            isPresented: $showSpeedFixHelp,
                            arrowEdge: .trailing
                        ) {
                            speedFixHelp
                        }
                    }

                }
                Spacer()
                Toggle(
                    "",
                    isOn: $draft.speedFixEnabled
                )
                .labelsHidden()
                .frame(width: 160)
            }
            .settingsListRow()

            HStack {
                GlowText("Track Gap")
                Spacer()
                Picker(
                    "",
                    selection: $draft.trackGap
                ) {
                    ForEach(TrackGap.allCases, id: \.self) { gap in
                        GlowText(gap.displayName)
                            .tag(gap)
                    }
                }
                .labelsHidden()
                .frame(width: 160)
            }
            .settingsListRow()
        }
        .frame(
            maxWidth: .infinity,
            alignment: .leading
        )
    }

    private var speedFixHelp: some View {
        VStack(
            alignment: .leading,
            spacing: 12
        ) {
            GlowText("Enable Speed Fix")
                .font(.headline)

            GlowText("This is a workaround for a known Speed Transition problem in the original playback path. Under some repeated speed changes, the audio can become severely distorted or, very rarely, fall into a silent or invalid render state.")

            GlowText("Scope: Speed Fix applies only to the System playback algorithm. SoundTouch and Signalsmith use their own independent playback pipelines and are not affected by this setting.")
                .foregroundStyle(.secondary)

            GlowText("What it changes")
                .font(.subheadline.weight(.semibold))

            GlowText("Instead of continuously reusing the same playback lane, Speed Fix alternates between two preconnected audio lanes. When Speed changes, the inactive lane is reconfigured and scheduled from the current playback position, then becomes the audible lane.")

            GlowText("Why")
                .font(.subheadline.weight(.semibold))

            GlowText("The exact underlying cause has not been proven. The separate-lane approach is being used because repeated testing suggests it can avoid the problematic long-lived playback state while keeping the existing AVFoundation playback core.")

            GlowText("If disabled")
                .font(.subheadline.weight(.semibold))

            GlowText("Audio Player returns to the original single-lane playback path. This may reduce the small transition overhead, but it can re-expose the Speed Transition distortion and silence problems described above.")
                .foregroundStyle(.secondary)

            GlowText("If you have a better solution, please contact me at hkplayergif.dev@gmail.com.")
                .foregroundStyle(.secondary)
        }
        .padding(16)
        .frame(width: 420)
    }

    private var adjustmentAccuracySection: some View {
        VStack(
            alignment: .leading,
            spacing: 0
        ) {
            GlowText("Adjustment Accuracy")
                .font(.headline)

            HStack {
                GlowText("Pitch")
                Spacer()
                Picker(
                    "",
                    selection: $draft.pitchAdjustmentAccuracy
                ) {
                    GlowText("Semitones")
                        .tag(
                            PitchAdjustmentAccuracy.semitone
                        )
                    GlowText("0.1")
                        .tag(
                            PitchAdjustmentAccuracy.tenth
                        )
                    GlowText("0.01")
                        .tag(
                            PitchAdjustmentAccuracy.hundredth
                        )
                }
                .labelsHidden()
                .frame(width: 160)
            }
            .settingsListRow()

            HStack {
                GlowText("Speed")
                Spacer()
                Picker(
                    "",
                    selection: $draft.speedAdjustmentStep
                ) {
                    GlowText("1%")
                        .tag(0.01)
                    GlowText("5%")
                        .tag(0.05)
                    GlowText("10%")
                        .tag(0.10)
                }
                .labelsHidden()
                .frame(width: 160)
            }
            .settingsListRow()

            HStack {
                GlowText("Volume")
                Spacer()
                Picker(
                    "",
                    selection: $draft.volumeAdjustmentStep
                ) {
                    GlowText("1%")
                        .tag(0.01)
                    GlowText("5%")
                        .tag(0.05)
                    GlowText("10%")
                        .tag(0.10)
                }
                .labelsHidden()
                .frame(width: 160)
            }
            .settingsListRow()
        }
        .frame(
            maxWidth: .infinity,
            alignment: .leading
        )
    }

    private var progressSection: some View {
        VStack(
            alignment: .leading,
            spacing: 0
        ) {
            GlowText("Progress Bar")
                .font(.headline)

            HStack {
                GlowText("Progress Save Mode")

                Spacer()

                Picker(
                    "",
                    selection: $draft.progressSaveMode
                ) {
                    GlowText("Never")
                        .tag(
                            ProgressSaveMode.never
                        )

                    GlowText("Every Second")
                        .tag(
                            ProgressSaveMode.everySecond
                        )

                    GlowText("Every 5 Seconds")
                        .tag(
                            ProgressSaveMode.everyFiveSeconds
                        )

                    GlowText("Every 10 Seconds")
                        .tag(
                            ProgressSaveMode.everyTenSeconds
                        )
                }
                .labelsHidden()
                .frame(width: 160)
            }
            .settingsListRow()
        }
        .frame(
            maxWidth: .infinity,
            alignment: .leading
        )
    }

    private var playlistSection: some View {
        VStack(
            alignment: .leading,
            spacing: 0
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
            .offset(y: 1)
        }
        .frame(
            maxWidth: .infinity,
            alignment: .leading
        )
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

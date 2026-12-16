import SwiftUI

struct SettingsPlaybackSection: View {
    @Environment(\.visualStyleContext) private var visualStyle
    @Binding var draft: SettingsState
    @State private var showSpeedFixHelp = false

    var body: some View {
        VStack(
            alignment: .leading,
            spacing: visualStyle.usesEnhancedAppearance ? 0 : 10
        ) {
            GlowText("Playback")
                .font(.headline)

            HStack {
                GlowText("Player UI")
                Spacer()
                SettingsOptionPicker(
                    selection: $draft.playerUI,
                    options: PlayerUIStyle.allCases.map {
                        SettingsPickerOption(value: $0, title: $0.displayName)
                    }
                )
                .frame(width: 160)
            }
            .settingsListRow()

            HStack {
                GlowText("Playback Processing Mode")
                Spacer()
                SettingsOptionPicker(
                    selection: $draft.playbackProcessingMode,
                    options: [
                        SettingsPickerOption(value: .native, title: "Native"),
                        SettingsPickerOption(value: .processed, title: "Processed")
                    ]
                )
                .frame(width: 160)
            }
            .settingsListRow()

            HStack {
                GlowText("Processing Algorithm")
                Spacer()
                SettingsOptionPicker(
                    selection: $draft.audioProcessingAlgorithm,
                    options: AudioProcessingAlgorithm.allCases.map {
                        SettingsPickerOption(value: $0, title: $0.displayName)
                    }
                )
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
                SettingsOptionPicker(
                    selection: $draft.trackGap,
                    options: TrackGap.allCases.map {
                        SettingsPickerOption(value: $0, title: $0.displayName)
                    }
                )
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
}

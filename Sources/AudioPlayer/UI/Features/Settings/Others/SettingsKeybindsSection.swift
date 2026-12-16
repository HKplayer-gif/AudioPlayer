import SwiftUI

struct SettingsKeybindsSection: View {
    @Environment(\.visualStyleContext) private var visualStyle
    @Binding var draft: SettingsState
    @State private var showF7RestartHelp = false

    private var quickKeyActionTitle: String {
        switch draft.mouseSideButtonAction {
        case .track: return "Track"
        case .pitch: return "Pitch"
        case .speed: return "Speed"
        case .volume: return "Volume"
        }
    }

    @ViewBuilder
    private func quickKeyActionOption(
        _ action: MouseSideButtonAction,
        title: String
    ) -> some View {
        Button {
            draft.mouseSideButtonAction = action
        } label: {
            if draft.mouseSideButtonAction == action {
                Label(title, systemImage: "checkmark")
            } else {
                Text(title)
            }
        }
    }

    var body: some View {
        VStack(
            alignment: .leading,
            spacing: visualStyle.usesEnhancedAppearance ? 0 : 10
        ) {
            GlowText("Keybinds")
                .font(.headline)

            HStack {
                GlowText("Enable Quick Keys")
                Spacer()
                Toggle(
                    "",
                    isOn: $draft.quickKeysEnabled
                )
                .labelsHidden()
                .frame(width: 160)
            }
            .settingsListRow()

            Spacer()
                .frame(height: 6)

            HStack {
                GlowText(
                    "Enable Track Navigation (F7 / F9 — Previous / Next)"
                )
                Spacer()
                Toggle(
                    "",
                    isOn: $draft.quickTrackNavigationEnabled
                )
                .labelsHidden()
                .frame(width: 160)
            }
            .settingsListRow()

            HStack {
                GlowText("Enable Advanced F7")

                Button {
                    showF7RestartHelp = true
                } label: {
                    Image(systemName: "questionmark.circle")
                }
                .buttonStyle(.plain)
                .popover(
                    isPresented: $showF7RestartHelp,
                    arrowEdge: .trailing
                ) {
                    SettingsAdvancedF7HelpView()
                }

                Spacer()

                Toggle(
                    "",
                    isOn: $draft.f7RestartBehaviorEnabled
                )
                .labelsHidden()
                .frame(width: 160)
            }
            .settingsListRow()

            HStack {
                GlowText(
                    "Enable Playback Control (F8 — Play / Pause)"
                )
                Spacer()
                Toggle(
                    "",
                    isOn: $draft.quickPlayPauseEnabled
                )
                .labelsHidden()
                .frame(width: 160)
            }
            .settingsListRow()

            HStack {
                GlowText("Enable Arrow Key Seeking (← / →)")
                Spacer()
                Toggle(
                    "",
                    isOn: $draft.arrowKeySeekingEnabled
                )
                .labelsHidden()
                .frame(width: 160)
            }
            .settingsListRow()

            HStack {
                GlowText("Seek Accuracy")
                Spacer()
                SettingsOptionPicker(
                    selection: $draft.seekStep,
                    options: SeekStep.allCases.map {
                        SettingsPickerOption(value: $0, title: $0.displayName)
                    }
                )
                .frame(width: 160)
            }
            .settingsListRow()

            Spacer()
                .frame(height: 6)

            HStack {
                GlowText("Enable Adjustment Quick Key (Mouse 4 / Mouse 5)*")
                Spacer()
                Toggle(
                    "",
                    isOn: $draft.mouseSideButtonsEnabled
                )
                .labelsHidden()
                .frame(width: 160)
            }
            .settingsListRow()

            HStack {
                GlowText("Enable Adjustment Quick Key (Shift + Previous / Shift + Next)*")
                Spacer()
                Toggle(
                    "",
                    isOn: $draft.shiftF7F9SideButtonsEnabled
                )
                .labelsHidden()
                .frame(width: 160)
            }
            .settingsListRow()

            HStack {
                GlowText("Reverse Mouse Side Button")
                Spacer()
                Toggle(
                    "",
                    isOn: $draft.mouseSideButtonsReversed
                )
                .labelsHidden()
                .frame(width: 160)
            }
            .settingsListRow()

            HStack {
                GlowText("Quick Key Adjustment Action")
                Spacer()
                if visualStyle.usesEnhancedAppearance {
                    Menu {
                        quickKeyActionOption(.track, title: "Track")
                        quickKeyActionOption(.pitch, title: "Pitch")
                        quickKeyActionOption(.speed, title: "Speed")
                        quickKeyActionOption(.volume, title: "Volume")
                    } label: {
                        HStack(spacing: 8) {
                            Text(quickKeyActionTitle)
                            Spacer(minLength: 0)
                            Image(systemName: "chevron.down")
                                .font(.caption2.weight(.semibold))
                        }
                        .frame(width: 144)
                    }
                    .modifier(EnhancedToolbarButtonChrome(glowIntensity: 0.65))
                    .frame(width: 160)
                } else {
                    Picker(
                        "",
                        selection: $draft.mouseSideButtonAction
                    ) {
                        Text("Track").tag(MouseSideButtonAction.track)
                        Text("Pitch").tag(MouseSideButtonAction.pitch)
                        Text("Speed").tag(MouseSideButtonAction.speed)
                        Text("Volume").tag(MouseSideButtonAction.volume)
                    }
                    .labelsHidden()
                    .modifier(EnhancedSettingsPickerChrome())
                    .frame(width: 160)
                }
            }
            .settingsListRow()
        }
        .frame(
            maxWidth: .infinity,
            alignment: .leading
        )
    }


}

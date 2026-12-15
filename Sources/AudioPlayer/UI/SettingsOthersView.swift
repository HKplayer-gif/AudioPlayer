import AppKit
import SwiftUI
import Carbon

struct SettingsOthersView: View {
    @State private var showSupportedFormatsInfo = false
    @State private var showBPMKeyInfo = false
    @State private var showThirdPartyCredits = false
    @State private var showProjectLicenseNotice = false

    @Environment(AppController.self) private var appController

    @State private var draft: SettingsState
    @State private var showDeleteAllUserDataAlert = false
    @State private var showF7RestartHelp = false
    @State private var showCopiedToast = false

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
        .onAppear {
            configureColorPanelAppearance()
        }
        .onChange(of: appController.isEnhancedAnimationEnabled) { _, _ in
            configureColorPanelAppearance()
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
        .foregroundStyle(appController.isEnhancedAnimationEnabled ? Color.white : Color.primary)
        .tint(appController.isEnhancedAnimationEnabled ? Color.white : nil)
    }

    // MARK: - Content

    private var content: some View {
        ScrollView {
            SettingsTransitionList(sections: [
                SettingsTransitionSection(id: "keybinds", content: AnyView(keybindsSection)),
                SettingsTransitionSection(id: "animation", content: AnyView(animationSection)),
                SettingsTransitionSection(id: "bpm-key", content: AnyView(bpmKeySection)),
                SettingsTransitionSection(id: "screen-effect", content: AnyView(screenEffectSection)),
                SettingsTransitionSection(id: "accessibility", content: AnyView(accessibilitySection)),
                SettingsTransitionSection(id: "diagnostics", content: AnyView(diagnosticsSection)),
                SettingsTransitionSection(id: "user-data", content: AnyView(userDataSection)),
                SettingsTransitionSection(id: "info", content: AnyView(infoSection)),
                SettingsTransitionSection(id: "support", content: AnyView(supportSection))
            ])
            .frame(maxWidth: .infinity, alignment: .topLeading)
            .padding()
            .background(GlowLaserScrollViewBridge())
        }
    }

    private var keybindsSection: some View {
        VStack(
            alignment: .leading,
            spacing: 0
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
                    f7RestartHelp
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
                Picker(
                    "",
                    selection: $draft.seekStep
                ) {
                    ForEach(SeekStep.allCases, id: \.self) { step in
                        GlowText(step.displayName)
                            .tag(step)
                    }
                }
                .labelsHidden()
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
                Picker(
                    "",
                    selection: $draft.mouseSideButtonAction
                ) {
                    GlowText("Track")
                        .tag(MouseSideButtonAction.track)
                    GlowText("Pitch")
                        .tag(MouseSideButtonAction.pitch)
                    GlowText("Speed")
                        .tag(
                            MouseSideButtonAction.speed
                        )

                    GlowText("Volume")
                        .tag(
                            MouseSideButtonAction.volume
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


    private var animationSection: some View {
        VStack(alignment: .leading, spacing: 0) {
            GlowText("Animation")
                .font(.headline)
                .padding(.bottom, 10)

            HStack {
                GlowText("Enable Animation")
                Spacer()
                Toggle("", isOn: $draft.enableAnimation)
                    .labelsHidden()
                    .frame(width: 160)
            }
            .settingsListRow()

            HStack(alignment: .center) {
                GlowText("Toggle Shortcut")
                Spacer()
                ScreenEffectHotKeyCaptureField(
                    keyLabel: (draft.animationTriggerShift ? "⇧ + " : "")
                        + draft.animationTriggerKeyLabel,
                    onCapture: { code, label, shift in
                        guard !(code == draft.screenEffectTriggerKeyCode
                            && shift == draft.screenEffectTriggerShift) else {
                            NSSound.beep()
                            return
                        }
                        draft.animationTriggerKeyCode = code
                        draft.animationTriggerKeyLabel = label
                        draft.animationTriggerShift = shift
                    },
                    onCancel: {}
                )
                .frame(width: 220, height: 32)
            }
            .settingsListRow()

            HStack {
                GlowText("Enable Liquid Glass")
                Spacer()
                Toggle("", isOn: $draft.enableLiquidGlass)
                    .labelsHidden()
                    .frame(width: 160)
            }
            .settingsListRow()

            HStack {
                GlowText("Theme Color")
                Spacer()
                Button("Reset") { draft.animationThemeColorHex = 0x101020 }
                    .modifier(EnhancedCapsuleButtonChrome())
                ColorPicker("", selection: themeColorBinding, supportsOpacity: false)
                    .labelsHidden()
                    .frame(width: 150)
                    .padding(appController.isEnhancedAnimationEnabled ? 4 : 0)
                    .background {
                        if appController.isEnhancedAnimationEnabled {
                            RoundedRectangle(cornerRadius: 6).fill(Color.black)
                        }
                    }
                    .overlay {
                        if appController.isEnhancedAnimationEnabled {
                            RoundedRectangle(cornerRadius: 6)
                                .strokeBorder(Color.white.opacity(0.92), lineWidth: 0.85)
                                .allowsHitTesting(false)
                        }
                    }
            }
            .settingsListRow()

            HStack {
                GlowText("UI Secondary Color")
                Spacer()
                Button("Reset") { draft.animationGlowColorHex = 0xFFF0D0 }
                    .modifier(EnhancedCapsuleButtonChrome())
                ColorPicker("", selection: glowColorBinding, supportsOpacity: false)
                    .labelsHidden()
                    .frame(width: 150)
                    .padding(appController.isEnhancedAnimationEnabled ? 4 : 0)
                    .background {
                        if appController.isEnhancedAnimationEnabled {
                            RoundedRectangle(cornerRadius: 6).fill(Color.black)
                        }
                    }
                    .overlay {
                        if appController.isEnhancedAnimationEnabled {
                            RoundedRectangle(cornerRadius: 6)
                                .strokeBorder(Color.white.opacity(0.92), lineWidth: 0.85)
                                .allowsHitTesting(false)
                        }
                    }
            }
            .settingsListRow()

            HStack {
                GlowText("Glow Color")
                Spacer()
                Button("Reset") { draft.animationSpotlightColorHex = 0x404060 }
                    .modifier(EnhancedCapsuleButtonChrome())
                ColorPicker("", selection: spotlightColorBinding, supportsOpacity: false)
                    .labelsHidden()
                    .frame(width: 150)
                    .padding(appController.isEnhancedAnimationEnabled ? 4 : 0)
                    .background {
                        if appController.isEnhancedAnimationEnabled {
                            RoundedRectangle(cornerRadius: 6).fill(Color.black)
                        }
                    }
                    .overlay {
                        if appController.isEnhancedAnimationEnabled {
                            RoundedRectangle(cornerRadius: 6)
                                .strokeBorder(Color.white.opacity(0.92), lineWidth: 0.85)
                                .allowsHitTesting(false)
                        }
                    }
            }
            .settingsListRow()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func configureColorPanelAppearance() {
        let panel = NSColorPanel.shared
        panel.appearance = nil
        panel.backgroundColor = .windowBackgroundColor
        panel.contentView?.wantsLayer = true
        panel.contentView?.layer?.backgroundColor = nil

        let frameView = panel.contentView?.superview
        frameView?.wantsLayer = true
        if appController.isEnhancedAnimationEnabled {
            frameView?.layer?.borderColor = NSColor.white.cgColor
            frameView?.layer?.borderWidth = 1
        } else {
            frameView?.layer?.borderColor = nil
            frameView?.layer?.borderWidth = 0
        }
    }

    private var themeColorBinding: Binding<Color> {
        Binding(
            get: { Color(rgbHex: draft.animationThemeColorHex) },
            set: { draft.animationThemeColorHex = $0.rgbHex }
        )
    }

    private var glowColorBinding: Binding<Color> {
        Binding(
            get: { Color(rgbHex: draft.animationGlowColorHex) },
            set: { draft.animationGlowColorHex = $0.rgbHex }
        )
    }

    private var spotlightColorBinding: Binding<Color> {
        Binding(
            get: { Color(rgbHex: draft.animationSpotlightColorHex) },
            set: { draft.animationSpotlightColorHex = $0.rgbHex }
        )
    }

    private var bpmKeySection: some View {
        VStack(alignment: .leading, spacing: 0) {
            GlowText("BPM & Key")
                .font(.headline)

            HStack {
                GlowText("Enable BPM & Key")
                Spacer()
                Toggle(
                    "",
                    isOn: Binding(
                        get: { draft.bpmKeyEnabled },
                        set: { enabled in
                            draft.bpmKeyEnabled = enabled
                            if !enabled {
                                draft.screenEffectEnabled = false
                            }
                        }
                    )
                )
                .labelsHidden()
                .frame(width: 160)
            }
            .settingsListRow()

            HStack(alignment: .firstTextBaseline, spacing: 8) {
                GlowText("Analyze the current track for musical key and beat information.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                Button { showBPMKeyInfo = true } label: {
                    Image(systemName: "questionmark.circle")
                }
                .buttonStyle(.plain)
                .popover(isPresented: $showBPMKeyInfo) {
                    VStack(alignment: .leading, spacing: 10) {
                        GlowText("BPM & Key Analysis").font(.headline)
                        GlowText("Uses Essentia (RhythmExtractor2013 and KeyExtractor) to analyze the current track's tempo, beat positions, and musical key.")
                        GlowText("Analysis may require additional memory. Enable this feature according to your needs.")
                            .foregroundStyle(.secondary)
                    }
                    .padding(16)
                    .frame(width: 360, alignment: .leading)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var screenEffectSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            GlowText("Screen Effect")
                .font(.headline)

            HStack {
                GlowText("Show effect toggle state in Current Playing tab")
                Spacer()
                Toggle(
                    "",
                    isOn: $draft.showEffectToggleStateInCurrentPlayingTab
                )
                .labelsHidden()
                .frame(width: 160)
            }
            .settingsListRow()

            Divider()

            HStack {
                GlowText("Beat Rate Multiplier")
                Spacer()
                Picker(
                    "",
                    selection: $draft.screenEffectBeatRateMultiplier
                ) {
                    ForEach(SettingsState.screenEffectBeatRateOptions, id: \.self) { multiplier in
                        GlowText(String(format: "%.3f×", multiplier))
                            .tag(multiplier)
                    }
                }
                .labelsHidden()
                .frame(width: 180)
            }
            .settingsListRow()

            numericSettingRow(
                title: "Red Channel Multiplier",
                value: $draft.screenEffectRedMultiplier,
                range: 0.0...1.0,
                precision: 5,
                suffix: "×",
                step: 0.00125
            )

            numericSettingRow(
                title: "Green Channel Multiplier",
                value: $draft.screenEffectGreenMultiplier,
                range: 0.0...1.0,
                precision: 5,
                suffix: "×",
                step: 0.00125
            )

            numericSettingRow(
                title: "Blue Channel Multiplier",
                value: $draft.screenEffectBlueMultiplier,
                range: 0.0...1.0,
                precision: 5,
                suffix: "×",
                step: 0.00125
            )

            numericSettingRow(
                title: "Pulse Strength",
                value: $draft.screenEffectStrength,
                range: 0.5...2.5,
                precision: 5,
                suffix: "×",
                step: 0.00125
            )

            durationSettingRow(
                title: "Hold Duration",
                value: $draft.screenEffectHoldDuration,
                range: 0...10
            )

            durationSettingRow(
                title: "Fade In Duration",
                value: $draft.screenEffectFadeInDuration,
                range: 0...5
            )

            durationSettingRow(
                title: "Fade Out Duration",
                value: $draft.screenEffectFadeOutDuration,
                range: 0...5
            )

            HStack(alignment: .center) {
                GlowText("Trigger Key")
                Spacer()
                ScreenEffectHotKeyCaptureField(
                    keyLabel: (draft.screenEffectTriggerShift ? "⇧ + " : "")
                        + draft.screenEffectTriggerKeyLabel,
                    onCapture: { code, label, shift in
                        guard !(code == draft.animationTriggerKeyCode
                            && shift == draft.animationTriggerShift) else {
                            NSSound.beep()
                            return
                        }
                        draft.screenEffectTriggerKeyCode = code
                        draft.screenEffectTriggerKeyLabel = label
                        draft.screenEffectTriggerShift = shift
                    },
                    onCancel: {}
                )
                .frame(width: 220, height: 32)
            }

        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func durationSettingRow(
        title: String,
        value: Binding<Double>,
        range: ClosedRange<Double>
    ) -> some View {
        numericSettingRow(
            title: title,
            value: value,
            range: range,
            precision: 3,
            suffix: " s",
            step: 0.125,
            visualUnit: 0.25
        )
    }

    private func numericSettingRow(
        title: String,
        value: Binding<Double>,
        range: ClosedRange<Double>,
        precision: Int,
        suffix: String,
        step: Double = 0.0025,
        visualUnit: Double? = nil
    ) -> some View {
        let steppedValue = Binding<Double>(
            get: { value.wrappedValue },
            set: { newValue in
                let snapped = (newValue / step).rounded() * step
                value.wrappedValue = min(
                    max(snapped, range.lowerBound),
                    range.upperBound
                )
            }
        )

        return HStack {
            GlowText(title)
            Spacer()
            NumericSettingTextField(
                value: value,
                range: range,
                precision: precision,
                suffix: suffix
            )
            WakeSlider(
                value: steppedValue,
                in: range,
                step: step,
                visualUnit: visualUnit ?? ((range.upperBound - range.lowerBound) / 48),
                accessibilityLabel: title
            )
            .overlay {
                if !appController.isEnhancedAnimationEnabled {
                    ShiftSliderFineAdjustment(value: value, range: range, step: step)
                        .allowsHitTesting(false)
                }
            }
            .frame(width: 180)
        }
            .settingsListRow()
    }

    private var accessibilitySection: some View {
        VStack(
            alignment: .leading,
            spacing: 10
        ) {
            GlowText("Permissions")
                .font(.headline)

            HStack {
                GlowText("Accessibility")
                Spacer()
                VStack(alignment: .trailing, spacing: 2) {
                    GlowText(appController.keybindManager.accessibilityListenerStatus)
                        .foregroundStyle(
                            appController.keybindManager.isEventTapActive
                                ? .green
                                : .secondary
                        )
                    if let description = appController.keybindManager.accessibilityRequirementDescription {
                        GlowText(description)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                .id(appController.accessibilityPermissionRefreshToken)

                Button("Refresh") {
                    appController.refreshAccessibilityPermissionStatus()
                }

                Button("Open Settings") {
                    appController.keybindManager.openAccessibilitySettings()
                }
            }
            .settingsListRow()
        }
        .frame(
            maxWidth: .infinity,
            alignment: .leading
        )
    }

    private var f7RestartHelp: some View {
        VStack(
            alignment: .leading,
            spacing: 12
        ) {
            GlowText("Advanced F7")
                .font(.headline)

            GlowText("When enabled, F7 uses the current playback position to decide whether to restart the current track or switch to the previous track.")

            GlowText("Behavior")
                .font(.subheadline.weight(.semibold))

            VStack(alignment: .leading, spacing: 6) {
                GlowText("• 10 seconds or less: switch to the previous track.")
                GlowText("• More than 10 seconds: restart the current track from the beginning.")
            }

            GlowText("When disabled, F7 follows the normal previous-track behavior.")
                .foregroundStyle(.secondary)
        }
        .padding(16)
        .frame(width: 360)
    }

    private var diagnosticsSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            GlowText("Diagnostics")
                .font(.headline)
            GlowText("A lightweight probe records process memory, system memory-pressure events, pointer-update activity, and audio mixer tap timing. It does not record audio content.")
                .font(.caption)
                .foregroundStyle(.secondary)
            HStack {
                GlowText("Audio Diagnostics Log")
                Spacer()
                Button("Open Log") {
                    AudioDiagnosticsProbe.shared.openLog()
                }
                .modifier(EnhancedToolbarButtonChrome())
            }
            .settingsListRow()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var userDataSection: some View {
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
            .offset(y: 1)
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

    private var supportSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            GlowText("Support Me")
                .font(.headline)
            GlowText("For feedback, questions, or support, you can contact me at:")
                .foregroundStyle(.secondary)
            Button {
                copySupportEmail()
            } label: {
                Label("hkplayergif.dev@gmail.com", systemImage: "doc.on.doc")
            }
            .buttonStyle(.borderless)
            .overlay(alignment: .bottomTrailing) {
                if showCopiedToast {
                    GlowText("Copied to Clipboard")
                        .font(.callout)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 7))
                        .transition(.opacity)
                        .offset(y: 42)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var projectLicenseNotice: some View {
        VStack(alignment: .leading, spacing: 12) {
            GlowText("Audio Player — Open Source License")
                .font(.headline)

            GlowText("Copyright © 2026 HKplayer-gif. Modified on November 12, 2026.")

            GlowText("Audio Player v4.51.4 and later are distributed under the GNU Affero General Public License, version 3 (AGPL-3.0-only).")

            GlowText("You may redistribute and modify this program under the terms of the AGPL-3.0. The program is provided without warranty, to the extent permitted by law.")

            GlowText("The corresponding source code and build materials are available from the Audio Player GitHub repository.")

            Button("Open Full AGPL-3.0 License") {
                openProjectLicense()
            }
            .buttonStyle(.link)
        }
        .frame(width: 390, alignment: .leading)
    }

    private func openProjectLicense() {
        guard let licenseURL = Bundle.module.url(
            forResource: "AudioPlayer-AGPL-3.0",
            withExtension: "txt",
            subdirectory: "ThirdPartyLicenses"
        ) else {
            return
        }

        NSWorkspace.shared.open(licenseURL)
    }

    private var thirdPartyCreditsInfo: some View {
        VStack(alignment: .leading, spacing: 12) {
            GlowText("Third-Party Audio Components")
                .font(.headline)

            GlowText("SoundTouch")
                .font(.subheadline.weight(.semibold))
            GlowText("SoundTouch by Olli Parviainen. Licensed under the GNU Lesser General Public License, version 2.1 (LGPL-2.1).")
            Link("SoundTouch project", destination: URL(string: "https://www.surina.net/soundtouch/")!)

            Divider()

            GlowText("Essentia")
                .font(.subheadline.weight(.semibold))
            GlowText("Essentia 2.1_beta5. Audio analysis for musical key, BPM, and beat timestamps. Licensed under GNU AGPL-3.0.")
            Link("Essentia source", destination: URL(string: "https://github.com/MTG/essentia")!)

            Divider()

            GlowText("FFmpeg")
                .font(.subheadline.weight(.semibold))
            GlowText("FFmpeg 9.0.2. Audio codec backend. This bundled build enables GPL components and is licensed under GNU GPL-3.0-or-later.")
            Link("FFmpeg source", destination: URL(string: "https://ffmpeg.org/")!)

            Divider()

            GlowText("Signalsmith Stretch")
                .font(.subheadline.weight(.semibold))
            GlowText("Signalsmith Stretch by Geraint Luff / Signalsmith Audio Ltd. Copyright © 2022. MIT License.")
            GlowText("Signalsmith Linear dependency by Signalsmith Audio. Copyright © 2025. MIT License.")
            Link("Signalsmith Stretch source", destination: URL(string: "https://github.com/Signalsmith-Audio/signalsmith-stretch")!)

        }
        .frame(width: 380, alignment: .leading)
    }

    private var supportedFormatsInfo: some View {
        VStack(alignment: .leading, spacing: 12) {
            GlowText("Supported Audio Formats")
                .font(.headline)

            GlowText("Playback / Library")
                .font(.subheadline.weight(.semibold))

            GlowText("MP3 (.mp3) — MPEG Layer III")
            GlowText("WAV (.wav) — Waveform Audio File Format")
            GlowText("FLAC (.flac) — Free Lossless Audio Codec")
            GlowText("OGG (.ogg) — Ogg container")
            GlowText("M4A (.m4a) — MPEG-4 audio")
            GlowText("AAC (.aac) — AAC audio")
            GlowText("AIFF (.aiff) — Audio Interchange File Format")

            Divider()

            GlowText("Export")
                .font(.subheadline.weight(.semibold))

            GlowText(
                "WAV, AIFF, M4A (AAC), MP3, FLAC, OGG (Vorbis), and AAC are available for export. WAV, AIFF, and M4A use native Apple encoding. MP3, FLAC, OGG (Vorbis), and raw AAC use the FFmpeg codec backend when FFmpeg is available."
            )
            .foregroundStyle(.secondary)

            GlowText(
                "If FFmpeg is not bundled with this build, it must be available on the Mac for MP3, FLAC, OGG, and raw AAC export."
            )
            .font(.caption)
            .foregroundStyle(.secondary)

            GlowText(
                "The playback list and export formats are separate: a format being playable does not automatically mean it can be exported."
            )
            .font(.caption)
            .foregroundStyle(.secondary)
        }
        .frame(width: 360, alignment: .leading)
    }

    private var appVersionDisplay: String {
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String
        return version.map { "v\($0)" } ?? "Development"
    }

    private var infoSection: some View {
        VStack(
            alignment: .leading,
            spacing: 0
        ) {
            GlowText("Info")
                .font(.headline)

            HStack {
                GlowText("Version")
                Spacer()
                GlowText(appVersionDisplay)
                    .foregroundStyle(.secondary)
            }
            .settingsListRow()

            HStack(alignment: .firstTextBaseline, spacing: 8) {
                GlowText("Supported Audio Formats")
                Spacer()

                Button {
                    showSupportedFormatsInfo = true
                } label: {
                    Image(systemName: "questionmark.circle")
                }
                .buttonStyle(.plain)
                .popover(isPresented: $showSupportedFormatsInfo) {
                    supportedFormatsInfo
                        .padding(16)
                }
            }

            HStack(alignment: .firstTextBaseline) {
                GlowText("Third-Party Audio Components")
                Spacer()
                Button {
                    showThirdPartyCredits = true
                } label: {
                    Image(systemName: "questionmark.circle")
                }
                .buttonStyle(.plain)
                .popover(isPresented: $showThirdPartyCredits) {
                    thirdPartyCreditsInfo
                        .padding(16)
                }
            }

            HStack(alignment: .firstTextBaseline) {
                GlowText("Open Source License")
                Spacer()
                Button {
                    showProjectLicenseNotice = true
                } label: {
                    Label("AGPL-3.0", systemImage: "info.circle")
                }
                .buttonStyle(.plain)
                .popover(isPresented: $showProjectLicenseNotice) {
                    projectLicenseNotice
                        .padding(16)
                }
            }

        }
        .frame(
            maxWidth: .infinity,
            alignment: .leading
        )
    }

    private func copySupportEmail() {
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.setString(
            "hkplayergif.dev@gmail.com",
            forType: .string
        )

        withAnimation(.easeInOut(duration: 0.15)) {
            showCopiedToast = true
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
            withAnimation(.easeInOut(duration: 0.15)) {
                showCopiedToast = false
            }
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
    }

    private func saveChanges() {
        appController.saveSettings(draft)
    }
}


private struct NumericSettingTextField: View {
    @Binding var value: Double
    let range: ClosedRange<Double>
    let precision: Int
    let suffix: String

    @State private var text = ""
    @FocusState private var isFocused: Bool

    var body: some View {
        HStack(spacing: 4) {
            TextField("", text: $text)
                .textFieldStyle(.roundedBorder)
                .multilineTextAlignment(.trailing)
                .monospacedDigit()
                .frame(width: 68)
                .focused($isFocused)
                .onAppear(perform: synchronizeText)
                .onSubmit(commit)
                .onChange(of: text) { _, newText in
                    applyValidText(newText)
                }
                .onChange(of: isFocused) { _, focused in
                    if !focused { commit() }
                }
                .onChange(of: value) { _, _ in
                    if !isFocused { synchronizeText() }
                }

            GlowText(suffix)
                .foregroundStyle(.secondary)
                .monospacedDigit()
        }
    }

    private func synchronizeText() {
        text = String(format: "%.*f", precision, value)
    }

    private func applyValidText(_ rawText: String) {
        let candidate = rawText.trimmingCharacters(in: .whitespacesAndNewlines)
        let decimalPattern = #"^[+-]?(?:[0-9]+(?:\.[0-9]*)?|\.[0-9]+)$"#
        guard candidate.range(of: decimalPattern, options: .regularExpression) != nil,
              let parsed = Double(candidate),
              parsed.isFinite,
              range.contains(parsed) else { return }
        let scale = pow(10.0, Double(precision))
        value = (parsed * scale).rounded() / scale
    }

    private func commit() {
        applyValidText(text)
        synchronizeText()
    }
}

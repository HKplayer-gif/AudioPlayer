import SwiftUI

struct SettingsView: View {

    private enum SettingsSection: Hashable {
        case nowPlaying
        case library
        case others
    }

    @Environment(AppController.self) private var appController
    @Environment(\.visualStyleContext) private var visualStyle

    @State private var selectedSection: SettingsSection
    @State private var pendingSection: SettingsSection?
    @State private var showingUnsavedChangesAlert = false

    @MainActor
    init(appController: AppController) {
        switch appController.persistence.appState.settingsSection {
        case "library":
            _selectedSection = State(initialValue: .library)
        case "others":
            _selectedSection = State(initialValue: .others)
        case "animation":
            _selectedSection = State(initialValue: .others)
        case "nowPlaying":
            _selectedSection = State(initialValue: .nowPlaying)
        default:
            _selectedSection = State(initialValue: .nowPlaying)
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            if visualStyle.usesEnhancedAppearance {
                JellyRadioBar(
                    options: [
                        JellyRadioOption(value: SettingsSection.nowPlaying, title: "Now Playing"),
                        JellyRadioOption(value: SettingsSection.library, title: "Library"),
                        JellyRadioOption(value: SettingsSection.others, title: "Others")
                    ],
                    selection: selectedSection,
                    isEnabled: visualStyle.effects.liquidGlassEnabled
                ) { section in
                    requestSectionChange(to: section)
                }
                .padding(.horizontal, 18)
                .padding(.vertical, 10)
            } else {
                NativeSectionSelector(
                    options: [
                        NativeSectionOption(value: SettingsSection.nowPlaying, title: "Now Playing"),
                        NativeSectionOption(value: SettingsSection.library, title: "Library"),
                        NativeSectionOption(value: SettingsSection.others, title: "Others")
                    ],
                    selection: selectedSection
                ) { section in
                    requestSectionChange(to: section)
                }
            }

            Divider()

            Group {
                switch selectedSection {
                case .nowPlaying:
                    SettingsNowPlayingView()

                case .library:
                    SettingsLibraryView()

                case .others:
                    SettingsOthersView()
                }
            }
            .frame(
                maxWidth: .infinity,
                maxHeight: .infinity
            )
            .alert(
                "Could Not Save Settings",
                isPresented: Binding(
                    get: { appController.settingsSaveErrorMessage != nil },
                    set: { isPresented in
                        if !isPresented {
                            appController.dismissSettingsSaveError()
                        }
                    }
                )
            ) {
                Button("OK") {
                    appController.dismissSettingsSaveError()
                }
            } message: {
                GlowText(appController.settingsSaveErrorMessage ?? "An unknown error occurred while saving settings.")
            }
        }
        .navigationTitle("Settings")
        .toggleStyle(EnhancedCheckboxToggleStyle())
        .onChange(of: selectedSection) { _, newSection in
            persistSection(newSection)
        }
        .alert(
            "Unsaved Changes",
            isPresented: $showingUnsavedChangesAlert
        ) {
            Button("Cancel", role: .cancel) {
                pendingSection = nil
            }

            Button("Leave", role: .destructive) {
                let section = pendingSection
                pendingSection = nil

                appController.setSettingsHasUnsavedChanges(false)

                if let section {
                    selectedSection = section
                }
            }
        } message: {
            GlowText("You have unsaved changes. Do you want to leave without saving?")
        }
        .onDisappear {
            appController.setSettingsHasUnsavedChanges(false)
        }
    }

    private func requestSectionChange(
        to section: SettingsSection
    ) {
        guard section != selectedSection else {
            return
        }

        if appController.hasUnsavedSettingsChanges {
            pendingSection = section
            showingUnsavedChangesAlert = true
        } else {
            selectedSection = section
        }
    }

    private func persistSection(
        _ section: SettingsSection
    ) {
        let value: String

        switch section {
        case .nowPlaying:
            value = "nowPlaying"

        case .library:
            value = "library"

        case .others:
            value = "others"
        }

        var appState = appController.persistence.appState
        appState.settingsSection = value
        appController.persistence.reportApp(appState)
    }
}

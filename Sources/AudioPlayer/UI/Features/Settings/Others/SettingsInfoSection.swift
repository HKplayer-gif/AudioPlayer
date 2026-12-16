import AppKit
import SwiftUI

struct SettingsInfoSection: View {
    @Environment(\.visualStyleContext) private var visualStyle
    @State private var showSupportedFormatsInfo = false
    @State private var showThirdPartyCredits = false
    @State private var showProjectLicenseNotice = false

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

    private var appVersionDisplay: String {
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String
        return version.map { "v\($0)" } ?? "Development"
    }

    var body: some View {
        VStack(
            alignment: .leading,
            spacing: visualStyle.usesEnhancedAppearance ? 0 : 10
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
                    SettingsSupportedFormatsInfoView()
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
                    SettingsThirdPartyCreditsInfoView()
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
                    SettingsProjectLicenseInfoView(onOpenLicense: openProjectLicense)
                        .padding(16)
                }
            }

        }
        .frame(
            maxWidth: .infinity,
            alignment: .leading
        )
    }
}

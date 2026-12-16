import SwiftUI

struct SettingsProjectLicenseInfoView: View {
    let onOpenLicense: () -> Void

    var body: some View {
VStack(alignment: .leading, spacing: 12) {
            GlowText("Audio Player — Open Source License")
                .font(.headline)

            GlowText("Copyright © 2026 HKplayer-gif. Modified on November 12, 2026.")

            GlowText("Audio Player v4.51.4 and later are distributed under the GNU Affero General Public License, version 3 (AGPL-3.0-only).")

            GlowText("You may redistribute and modify this program under the terms of the AGPL-3.0. The program is provided without warranty, to the extent permitted by law.")

            GlowText("The corresponding source code and build materials are available from the Audio Player GitHub repository.")

            Button("Open Full AGPL-3.0 License") {
                onOpenLicense()
            }
            .buttonStyle(.link)
        }
        .frame(width: 390, alignment: .leading)
    }
}

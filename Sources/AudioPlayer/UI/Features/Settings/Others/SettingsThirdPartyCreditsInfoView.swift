import SwiftUI

struct SettingsThirdPartyCreditsInfoView: View {
    var body: some View {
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
}

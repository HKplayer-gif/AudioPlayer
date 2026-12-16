import SwiftUI

struct SettingsSupportedFormatsInfoView: View {
    var body: some View {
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
}

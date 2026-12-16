import SwiftUI

struct SettingsAdvancedF7HelpView: View {
    var body: some View {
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
}

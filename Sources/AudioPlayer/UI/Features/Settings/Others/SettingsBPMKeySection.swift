import SwiftUI

struct SettingsBPMKeySection: View {
    @Environment(\.visualStyleContext) private var visualStyle
    @Binding var draft: SettingsState
    @State private var showBPMKeyInfo = false

    var body: some View {
        VStack(alignment: .leading, spacing: visualStyle.usesEnhancedAppearance ? 0 : 10) {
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
}

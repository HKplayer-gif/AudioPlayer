import SwiftUI

struct NowPlayingParameterControls: View {
    let player: Player

    @Environment(AppController.self) private var appController
    @Environment(\.visualStyleContext) private var visualStyle

    private var pitchCyclesAreActive: Bool {
        appController.isPitchCyclesPlaybackActive
    }

    private var pitchAdjustmentStep: Double {
        switch appController.settings.pitchAdjustmentAccuracy {
        case .semitone: return 1.0
        case .tenth: return 0.1
        case .hundredth: return 0.01
        }
    }

    private var pitchValueText: String {
        let format: String
        switch appController.settings.pitchAdjustmentAccuracy {
        case .semitone: format = "%+.0f"
        case .tenth: format = "%+.1f"
        case .hundredth: format = "%+.2f"
        }
        return String(format: format, player.pitch)
    }
    var body: some View {
        VStack(spacing: visualStyle.usesEnhancedAppearance ? 12 : 18) {
            parameterSection(
                title: "Pitch",
                valueText: pitchValueText,
                value: Binding(
                    get: { player.pitch },
                    set: { player.pitch = $0 }
                ),
                range: -12...12,
                step: pitchAdjustmentStep,
                visualUnit: 1,
                reset: { player.pitch = 0 }
            )
            .disabled(
                player.playbackProcessingMode == .native
                || pitchCyclesAreActive
            )

            parameterSection(
                title: "Speed",
                valueText: String(
                    format: "%.0f%%",
                    player.speed * 100
                ),
                value: Binding(
                    get: { player.speed * 100 },
                    set: { player.speed = $0 / 100 }
                ),
                range: 10...300,
                step: appController.settings.speedAdjustmentStep * 100,
                visualUnit: 10,
                reset: { player.speed = 1.0 }
            )
            .disabled(player.playbackProcessingMode == .native)

            parameterSection(
                title: "Volume",
                valueText: String(
                    format: "%.0f%%",
                    player.volume * 100
                ),
                value: Binding(
                    get: { player.volume * 100 },
                    set: { player.volume = $0 / 100 }
                ),
                range: 0...100,
                step: appController.settings.volumeAdjustmentStep * 100,
                visualUnit: 10,
                reset: { player.volume = 1.0 }
            )
        }
    }

    @ViewBuilder
    private func parameterSection(
        title: String,
        valueText: String,
        value: Binding<Double>,
        range: ClosedRange<Double>,
        step: Double?,
        visualUnit: Double? = nil,
        reset: @escaping () -> Void
    ) -> some View {

        HStack(spacing: 12) {

            VStack(
                alignment: .leading,
                spacing: visualStyle.usesEnhancedAppearance ? 4 : 8
            ) {

                GlowText("\(title): \(valueText)")

                if let step {

                    WakeSlider(
                        value: value,
                        in: range,
                        step: step,
                        visualUnit: visualUnit,
                        accessibilityLabel: title
                    )

                } else {

                    WakeSlider(
                        value: value,
                        in: range,
                        accessibilityLabel: title
                    )
                }
            }

            ResetButton(action: reset)
        }
    }
}

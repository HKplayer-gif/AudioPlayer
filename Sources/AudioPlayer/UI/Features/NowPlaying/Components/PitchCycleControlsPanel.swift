import SwiftUI
import AppKit

struct PitchCycleControlsPanel<TrackInfo: View>: View {
    @Environment(AppController.self) private var appController
    @Bindable var presentation: PitchCyclesPresentationState

    let coverImage: NSImage?
    let trackInfo: TrackInfo

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            GlowText("Offset")
                .font(.headline)

            HStack(spacing: 8) {
                TextField("0.00", text: $presentation.offsetText)
                    .frame(width: 76)
                    .textFieldStyle(.roundedBorder)
                    .onSubmit(commitPitchCyclesOffset)

                Button {
                    appController.pitchCycles.resetOffset()
                    syncPitchCycleOffsetText()
                } label: {
                    Image(systemName: "arrow.counterclockwise")
                }
                .buttonStyle(.borderless)
                .help("Reset Offset")
            }

            GlowText("−0.99 to +0.99")
                .font(.caption)
                .foregroundStyle(.secondary)

            if let current = appController.pitchCycles.currentEffectivePitch {
                Divider()
                GlowText(String(format: "Current Cycle Pitch: %+.2f", current))
                    .font(.title3)
                    .foregroundStyle(.secondary)
            }

            HStack(spacing: 8) {
                Button {
                    appController.pitchCycles.previousCycle()
                } label: {
                    Label("Previous", systemImage: "chevron.left")
                }
                .buttonStyle(.bordered)
                .disabled(appController.pitchCycles.sortedBasePitches.isEmpty)

                Button {
                    appController.pitchCycles.nextCycle()
                } label: {
                    Label("Next", systemImage: "chevron.right")
                }
                .buttonStyle(.bordered)
                .disabled(appController.pitchCycles.sortedBasePitches.isEmpty)
            }

            Spacer(minLength: 10)

            VStack(alignment: .leading, spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 8)
                        .fill(Color.black.opacity(0.75))

                    if let coverImage {
                        Image(nsImage: coverImage)
                            .resizable()
                            .scaledToFill()
                            .clipShape(RoundedRectangle(cornerRadius: 8))
                    } else {
                        GlowText("COVER")
                            .font(.headline)
                            .foregroundStyle(.white.opacity(0.75))
                    }
                }
                .frame(width: 200, height: 200)
                .clipShape(RoundedRectangle(cornerRadius: 8))

                trackInfo
                    .frame(maxWidth: .infinity, alignment: .leading)
            }

            Spacer(minLength: 10)

            HStack(spacing: 8) {
                Button("Reset") {
                    appController.pitchCycles.resetToDefault()
                    syncPitchCycleOffsetText()
                    presentation.listTransitionID = UUID()
                }

                Button("Cancel") {
                    appController.pitchCycles.restoreLastSaved()
                    syncPitchCycleOffsetText()
                    presentation.listTransitionID = UUID()
                }

                Button("Save", action: savePitchCycles)
                    .buttonStyle(.borderedProminent)
            }
        }
        .frame(width: 260, alignment: .topLeading)
        .onAppear(perform: syncPitchCycleOffsetText)
        .onChange(of: appController.pitchCycles.offset) { _, newValue in
            presentation.offsetText = String(format: "%.2f", newValue)
        }
        .alert(
            "Cannot Save Pitch Cycles",
            isPresented: Binding(
                get: { presentation.saveErrorMessage != nil },
                set: { visible in
                    if !visible { presentation.saveErrorMessage = nil }
                }
            )
        ) {
            Button("OK") { presentation.saveErrorMessage = nil }
        } message: {
            GlowText(presentation.saveErrorMessage ?? "")
        }
    }

    private func syncPitchCycleOffsetText() {
        presentation.offsetText = String(
            format: "%.2f",
            appController.pitchCycles.offset
        )
    }

    private func commitPitchCyclesOffset() {
        guard let value = Double(presentation.offsetText) else {
            syncPitchCycleOffsetText()
            return
        }

        let clamped = min(max(value, -0.99), 0.99)
        appController.pitchCycles.setOffset(clamped)
        presentation.offsetText = String(format: "%.2f", clamped)
    }

    private func savePitchCycles() {
        guard !appController.pitchCycles.selectedBasePitches.isEmpty else {
            presentation.saveErrorMessage = "At least one Base Pitch must be selected."
            return
        }

        commitPitchCyclesOffset()
        appController.pitchCycles.save()
        presentation.listTransitionID = UUID()
    }
}

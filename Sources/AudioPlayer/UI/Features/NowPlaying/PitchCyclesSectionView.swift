import SwiftUI
import AppKit

struct PitchCyclesSectionView<TrackInfo: View>: View {
    @Environment(AppController.self) private var appController

    let coverImage: NSImage?
    let trackInfo: TrackInfo

    init(
        coverImage: NSImage?,
        @ViewBuilder trackInfo: () -> TrackInfo
    ) {
        self.coverImage = coverImage
        self.trackInfo = trackInfo()
    }


    @State private var presentation = PitchCyclesPresentationState()

    var body: some View {
        pitchCyclesContent
    }

    private var pitchCyclesContent: some View {
        HStack(alignment: .top, spacing: 20) {
            PitchCycleBasePitchListView(
                presentation: presentation,
                onSortChange: setPitchCycleSortOrder,
                onSelectPitch: togglePitchCycleSelection
            )

            PitchCycleControlsPanel(
                presentation: presentation,
                coverImage: coverImage,
                trackInfo: trackInfo
            )
        }
        .padding(20)
    }

    private func setPitchCycleSortOrder(
        _ order: PitchCycleState.SortOrder
    ) {
        guard appController.pitchCycles.sortOrder != order else {
            return
        }

        appController.pitchCycles.setSortOrder(order)
        refreshPitchCycleList()
    }

    private func refreshPitchCycleList() {
        presentation.listTransitionID = UUID()
    }

    private func togglePitchCycleSelection(
        _ pitch: Int,
        isShiftPressed: Bool
    ) {
        let selected =
            appController.pitchCycles.selectedBasePitches

        if isShiftPressed,
           let anchor = presentation.selectionAnchor {
            let lower = min(anchor, pitch)
            let upper = max(anchor, pitch)

            let range = Set(lower...upper)
            let shouldClear = range.isSubset(of: selected)

            var updated = selected

            if shouldClear {
                updated.subtract(range)
            } else {
                updated.formUnion(range)
            }

            appController.pitchCycles.setSelection(updated)
            return
        }

        var updated = selected

        if updated.contains(pitch) {
            updated.remove(pitch)
        } else {
            updated.insert(pitch)
        }

        appController.pitchCycles.setSelection(updated)
        presentation.selectionAnchor = pitch
    }


}

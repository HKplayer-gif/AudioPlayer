import SwiftUI

private struct PitchCycleListItem: Identifiable {
    let pitch: Int
    var id: Int { pitch }
}

struct PitchCycleBasePitchListView: View {
    @Environment(AppController.self) private var appController
    @Environment(\.visualStyleContext) private var visualStyle
    @Bindable var presentation: PitchCyclesPresentationState

    let onSortChange: (PitchCycleState.SortOrder) -> Void
    let onSelectPitch: (Int, Bool) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                GlowText("Base Pitch")
                    .font(.headline)

                Spacer()

                SortControl(
                    sortOrder: appController.pitchCycles.sortOrder,
                    options: [
                        SortOption(
                            id: PitchCycleState.SortOrder.ascending,
                            title: "Ascend"
                        ),
                        SortOption(
                            id: PitchCycleState.SortOrder.descending,
                            title: "Descend"
                        )
                    ],
                    onSelect: onSortChange
                )
            }

            ScrollView {
                LazyVStack(alignment: .leading, spacing: 0) {
                    ListTransition<PitchCycleListItem, PitchCycleRow>(
                        items: appController.pitchCycles.availableBasePitches.map {
                            PitchCycleListItem(pitch: $0)
                        },
                        isInteractionEnabled: { _ in true },
                        isRapidScrolling: false,
                        transitionID: presentation.listTransitionID
                    ) { item, _ in
                        PitchCycleRow(
                            title: item.pitch >= 0 ? "+\(item.pitch)" : "\(item.pitch)",
                            isSelected: appController.pitchCycles.selectedBasePitches.contains(item.pitch),
                            onSelect: { isShiftPressed in
                                onSelectPitch(item.pitch, isShiftPressed)
                            }
                        )
                    }
                    .padding(.vertical, 2)
                }
            }
            .background(GlowLaserScrollViewBridge())
            .frame(minWidth: 300, maxWidth: .infinity)
            .background {
                RoundedRectangle(cornerRadius: 8)
                    .fill(
                        visualStyle.usesEnhancedAppearance
                            ? EnhancedPalette.panel(themeHex: visualStyle.theme.themeColorHex)
                            : Color(nsColor: .controlBackgroundColor)
                    )
            }
            .overlay {
                RoundedRectangle(cornerRadius: 8)
                    .stroke(Color.secondary.opacity(0.25), lineWidth: 1)
            }
        }
    }
}

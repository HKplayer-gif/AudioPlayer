import SwiftUI
import UniformTypeIdentifiers

struct PlaylistDetailHeaderView: View {
    let playlistID: UUID
    @Bindable var presentation: PlaylistDetailPresentationState
    let canSelectAll: Bool
    let canDeselectAll: Bool
    let onAddFiles: () -> Void
    let onDropFiles: ([NSItemProvider]) -> Void
    let onRefresh: () -> Void
    let onSelectAll: () -> Void
    let onDeselectAll: () -> Void
    let onBack: () -> Void

    @ViewBuilder
    var body: some View {

        switch presentation.mode {

        case .normal:
            PlaylistNormalHeaderView(
                playlistID: playlistID,
                presentation: presentation,
                onAddFiles: onAddFiles,
                onDropFiles: onDropFiles,
                onBack: onBack
            )

        case .more:
            PlaylistMoreHeaderView(
                playlistID: playlistID,
                presentation: presentation,
                onRefresh: onRefresh,
                onBack: onBack
            )

        case .select:
            PlaylistSelectHeaderView(
                playlistID: playlistID,
                presentation: presentation,
                canSelectAll: canSelectAll,
                canDeselectAll: canDeselectAll,
                onSelectAll: onSelectAll,
                onDeselectAll: onDeselectAll,
                onBack: onBack
            )
        }
    }
}

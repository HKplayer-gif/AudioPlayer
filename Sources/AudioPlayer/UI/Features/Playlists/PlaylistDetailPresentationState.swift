import Foundation
import Observation

enum PlaylistDetailMode {
    case normal
    case more
    case select
}

enum PlaylistAddAlert: Identifiable {
    case failed
    case duplicate

    var id: Self { self }
}

/// Ephemeral UI state for the Playlist Detail feature.
/// Playlist records and mutations remain owned by PlaylistStore.
@MainActor
@Observable
final class PlaylistDetailPresentationState {
    var mode: PlaylistDetailMode = .normal
    var selectedItemIDs: Set<UUID> = []
    var selectionAnchorID: UUID?
    var listTransitionID = UUID()

    var showCleanPlaylistConfirmation = false
    var showDeleteItemsConfirmation = false
    var pendingDeleteItemIDs: Set<UUID> = []
    var failedAddURLs: [URL] = []
    var duplicateAddURLs: [URL] = []
    var activeAddAlert: PlaylistAddAlert?

    var isAddDropTargeted = false
    var isPlaylistDropTargeted = false

    func canSelectAll(in items: [PlaylistItem]) -> Bool {
        let allIDs = Set(items.map(\.id))
        return !allIDs.isEmpty && selectedItemIDs != allIDs
    }

    var canDeselectAll: Bool {
        !selectedItemIDs.isEmpty
    }

    func toggleSelection(
        _ itemID: UUID,
        isShiftPressed: Bool,
        in items: [PlaylistItem]
    ) {
        if isShiftPressed,
           let anchorID = selectionAnchorID,
           let anchorIndex = items.firstIndex(where: { $0.id == anchorID }),
           let targetIndex = items.firstIndex(where: { $0.id == itemID }) {
            let lowerIndex = min(anchorIndex, targetIndex)
            let upperIndex = max(anchorIndex, targetIndex)
            let rangeItems = items[lowerIndex...upperIndex]
            let shouldClear = rangeItems.allSatisfy {
                selectedItemIDs.contains($0.id)
            }

            for item in rangeItems {
                if shouldClear {
                    selectedItemIDs.remove(item.id)
                } else {
                    selectedItemIDs.insert(item.id)
                }
            }
            return
        }

        if selectedItemIDs.contains(itemID) {
            selectedItemIDs.remove(itemID)
        } else {
            selectedItemIDs.insert(itemID)
        }
        selectionAnchorID = itemID
    }

    func selectAll(in items: [PlaylistItem]) {
        guard canSelectAll(in: items) else { return }
        selectedItemIDs = Set(items.map(\.id))
        selectionAnchorID = nil
    }

    func deselectAll() {
        guard canDeselectAll else { return }
        selectedItemIDs.removeAll()
        selectionAnchorID = nil
    }
}

import Foundation
import Observation

@MainActor
@Observable
final class PlaylistHomePresentationState {
    var selectedPlaylistID: UUID?
    var activePlaylistID: UUID?
    var showDeleteConfirmation = false
    var showRenameSheet = false
    var renameText = ""
}

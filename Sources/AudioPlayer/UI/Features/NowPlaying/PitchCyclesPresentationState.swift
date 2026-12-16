import Foundation
import Observation

@MainActor
@Observable
final class PitchCyclesPresentationState {
    var selectionAnchor: Int?
    var listTransitionID = UUID()
    var offsetText = ""
    var saveErrorMessage: String?
}

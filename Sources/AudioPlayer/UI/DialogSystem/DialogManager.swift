import Foundation
import Observation

@MainActor
@Observable
final class DialogManager {
    private(set) var presentations: [DialogPresentation] = []

    var activePresentation: DialogPresentation? {
        presentations.first
    }

    func present(_ model: DialogModel, visualMode: DialogVisualMode) {
        presentations.append(
            DialogPresentation(model: model, visualMode: visualMode)
        )
    }

    func dismiss() {
        guard let activeID = presentations.first?.id else { return }
        dismiss(id: activeID)
    }

    func dismiss(id: UUID) {
        guard presentations.first?.id == id else { return }
        let dismissed = presentations.removeFirst()
        dismissed.model.onDismiss?()
    }

    func perform(_ action: DialogAction) {
        guard let presentation = presentations.first,
              presentation.model.actions.contains(where: { $0.id == action.id }) else {
            return
        }

        presentations.removeFirst()
        action.handler()
    }
}

import SwiftUI

@MainActor
struct DialogAction: Identifiable {
    enum Role {
        case normal
        case cancel
        case destructive
    }

    let id = UUID()
    let title: String
    let role: Role
    let handler: @MainActor () -> Void

    init(
        _ title: String,
        role: Role = .normal,
        handler: @escaping @MainActor () -> Void
    ) {
        self.title = title
        self.role = role
        self.handler = handler
    }
}

@MainActor
struct DialogModel: Identifiable {
    let id = UUID()
    let title: String
    let message: String
    let symbolName: String?
    let actions: [DialogAction]
    let dismissOnBackdrop: Bool
    let onDismiss: (@MainActor () -> Void)?

    init(
        title: String,
        message: String,
        symbolName: String? = nil,
        actions: [DialogAction],
        dismissOnBackdrop: Bool = false,
        onDismiss: (@MainActor () -> Void)? = nil
    ) {
        self.title = title
        self.message = message
        self.symbolName = symbolName
        self.actions = actions
        self.dismissOnBackdrop = dismissOnBackdrop
        self.onDismiss = onDismiss
    }
}

enum DialogVisualMode {
    case standard
    case animation
}

@MainActor
struct DialogPresentation: Identifiable {
    let id: UUID
    let model: DialogModel
    let visualMode: DialogVisualMode

    init(model: DialogModel, visualMode: DialogVisualMode) {
        self.id = model.id
        self.model = model
        self.visualMode = visualMode
    }
}

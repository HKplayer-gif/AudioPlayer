import SwiftUI

struct BasicDialogRenderer: View {
    let manager: DialogManager
    @State private var presentedDialogID: UUID?

    private var isPresented: Binding<Bool> {
        Binding(
            get: { manager.activePresentation?.visualMode == .standard },
            set: { isPresented in
                if !isPresented,
                   let presentedDialogID,
                   manager.activePresentation?.id == presentedDialogID {
                    manager.dismiss(id: presentedDialogID)
                }
            }
        )
    }

    var body: some View {
        Color.clear
            .frame(width: 0, height: 0)
            .onChange(of: manager.activePresentation?.id) { _, newID in
                presentedDialogID = newID
            }
            .alert(
                manager.activePresentation?.model.title ?? "",
                isPresented: isPresented
            ) {
                if let model = manager.activePresentation?.model {
                    ForEach(model.actions) { action in
                        Button(action.title, role: buttonRole(for: action.role)) {
                            manager.perform(action)
                        }
                    }
                }
            } message: {
                if let message = manager.activePresentation?.model.message {
                    Text(message)
                }
            }
    }

    private func buttonRole(for role: DialogAction.Role) -> ButtonRole? {
        switch role {
        case .normal: return nil
        case .cancel: return .cancel
        case .destructive: return .destructive
        }
    }
}

import SwiftUI

struct DialogHost: View {
    let manager: DialogManager
    let animationGlowColor: Color

    var body: some View {
        ZStack {
            // Keep the native alert presenter mounted so a newly queued standard
            // dialog is presented from a stable SwiftUI host.
            BasicDialogRenderer(manager: manager)

            if let presentation = manager.activePresentation,
               presentation.visualMode == .animation {
                AdvancedDialogRenderer(
                    manager: manager,
                    model: presentation.model,
                    glowColor: animationGlowColor
                )
            }
        }
        .animation(.easeInOut(duration: 0.2), value: manager.activePresentation?.id)
    }
}

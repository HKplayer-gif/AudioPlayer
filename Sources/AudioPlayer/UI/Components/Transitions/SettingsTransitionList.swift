import SwiftUI

struct SettingsTransitionSection: Identifiable {
    let id: String
    let content: AnyView
}

struct SettingsTransitionList: View {
    let sections: [SettingsTransitionSection]
    @State private var transitionID = UUID()

    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            ListTransition<SettingsTransitionSection, AnyView>(
                items: sections,
                isInteractionEnabled: { _ in true },
                isRapidScrolling: false,
                transitionID: transitionID
            ) { section, _ in
                section.content
            }
        }
    }
}

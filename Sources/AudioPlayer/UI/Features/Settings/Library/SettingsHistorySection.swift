import SwiftUI

struct SettingsHistorySection: View {
    @Environment(\.visualStyleContext) private var visualStyle
    @Environment(AppController.self) private var appController
    @Binding var draft: SettingsState
    @State private var showDeleteHistoryAlert = false

    var body: some View {
        VStack(
            alignment: .leading,
            spacing: visualStyle.usesEnhancedAppearance ? 0 : 10
        ) {
            GlowText("History")
                .font(.headline)

            HStack {
                GlowText("Maximum History Records")
                Spacer()
                SettingsOptionPicker(
                    selection: $draft.historyCapacity,
                    options: [10, 50, 100, 250, 500].map {
                        SettingsPickerOption(value: $0, title: String($0))
                    }
                )
                .frame(width: 100)
            }
            .settingsListRow()

            Button("Delete All History Data", role: .destructive) {
                showDeleteHistoryAlert = true
            }
            .modifier(EnhancedDestructiveButtonChrome())
            .offset(y: 2)

        }
        .frame(
            maxWidth: .infinity,
            alignment: .leading
        )
        .alert(
            "Delete All History Data?",
            isPresented: $showDeleteHistoryAlert
        ) {
            Button("Delete All", role: .destructive) {
                appController.history.clear()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            GlowText("This will permanently remove all history records.")
        }
}
}

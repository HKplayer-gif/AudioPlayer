import AppKit
import SwiftUI

struct SettingsSupportSection: View {
    @Environment(\.visualStyleContext) private var visualStyle
    @State private var showCopiedToast = false

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            GlowText("Support Me")
                .font(.headline)
            GlowText("For feedback, questions, or support, you can contact me at:")
                .foregroundStyle(.secondary)
            Button {
                copySupportEmail()
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "doc.on.doc")
                    GlowText("hkplayergif.dev@gmail.com")
                }
                .foregroundStyle(visualStyle.usesEnhancedAppearance ? Color.white : Color.primary)
            }
            .buttonStyle(.borderless)
            .overlay(alignment: .bottomTrailing) {
                if showCopiedToast {
                    GlowText("Copied to Clipboard")
                        .font(.callout)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 7))
                        .transition(.opacity)
                        .offset(y: 42)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func copySupportEmail() {
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.setString(
            "hkplayergif.dev@gmail.com",
            forType: .string
        )

        withAnimation(.easeInOut(duration: 0.15)) {
            showCopiedToast = true
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
            withAnimation(.easeInOut(duration: 0.15)) {
                showCopiedToast = false
            }
        }
    }
}

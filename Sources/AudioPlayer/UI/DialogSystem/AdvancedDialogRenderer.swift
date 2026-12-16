import SwiftUI

struct AdvancedDialogRenderer: View {
    let manager: DialogManager
    let model: DialogModel
    let glowColor: Color

    var body: some View {
        ZStack {
            Color.black.opacity(0.42)
                .ignoresSafeArea()
                .contentShape(Rectangle())
                .onTapGesture {
                    if model.dismissOnBackdrop {
                        manager.dismiss()
                    }
                }
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 16) {
                HStack(spacing: 10) {
                    if let symbolName = model.symbolName {
                        Image(systemName: symbolName)
                            .foregroundStyle(Color.orange)
                            .accessibilityHidden(true)
                    }

                    GlowText(model.title)
                        .font(.headline)
                        .accessibilityAddTraits(.isHeader)
                }

                GlowText(model.message)
                    .font(.body)
                    .foregroundStyle(.white.opacity(0.88))
                    .fixedSize(horizontal: false, vertical: true)

                HStack(spacing: 10) {
                    Spacer(minLength: 0)
                    ForEach(model.actions) { action in
                        actionButton(action)
                    }
                }
            }
            .padding(20)
            .frame(width: 390)
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(Color.white.opacity(0.26), lineWidth: 0.9)
                    .allowsHitTesting(false)
            }
            .shadow(color: .black.opacity(0.35), radius: 24, y: 12)
            .shadow(color: glowColor.opacity(0.24), radius: 12)
            .transition(.scale(scale: 0.94).combined(with: .opacity))
            .accessibilityElement(children: .contain)
        }
        .zIndex(100)
    }

    @ViewBuilder
    private func actionButton(_ action: DialogAction) -> some View {
        let button = Button(action.title) {
            manager.perform(action)
        }

        switch action.role {
        case .destructive:
            button.modifier(EnhancedDestructiveButtonChrome())
        case .normal, .cancel:
            button.modifier(EnhancedToolbarButtonChrome())
        }
    }
}

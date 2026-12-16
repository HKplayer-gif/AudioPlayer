import SwiftUI

struct ResetButton: View {

    @Environment(\.visualStyleContext) private var visualStyle

    let action: () -> Void

    @State private var isHovered = false
    @State private var isActivated = false
    @State private var feedbackTask: Task<Void, Never>?

    var body: some View {
        Group {
            if visualStyle.usesEnhancedAppearance {
                enhancedButton
            } else {
                nativeButton
            }
        }
        .onChange(of: visualStyle.usesEnhancedAppearance) { _, _ in
            isHovered = false
        }
    }

    private var nativeButton: some View {
        Button(action: triggerReset) {
            Image(systemName: "arrow.counterclockwise")
                .font(.body)
                .frame(width: 40, height: 32)
                .background {
                    RoundedRectangle(cornerRadius: 7)
                        .fill(
                            isActivated
                                ? Color.primary.opacity(0.18)
                                : isHovered
                                    ? Color.primary.opacity(0.08)
                                    : Color.clear
                        )
                }
                .contentShape(RoundedRectangle(cornerRadius: 7))
        }
        .buttonStyle(.borderless)
        .onHover { hovering in
            isHovered = hovering
        }
        .help("Reset")
        .onDisappear(perform: cancelFeedback)
    }

    private var enhancedButton: some View {
        Button(action: triggerReset) {
            Image(systemName: "arrow.counterclockwise")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(Color.white)
                .frame(width: 32, height: 32)
                .background {
                    Circle()
                        .fill(isHovered || isActivated ? Color(rgbHex: 0x202020) : Color.black)
                }
                .overlay {
                    Circle()
                        .strokeBorder(Color.white.opacity(0.92), lineWidth: 1)
                }
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .onHover { hovering in
            withAnimation(.easeOut(duration: 0.1)) {
                isHovered = hovering
            }
        }
        .help("Reset")
        .onDisappear(perform: cancelFeedback)
    }

    private func triggerReset() {
        action()
        feedbackTask?.cancel()
        withAnimation(.easeOut(duration: 0.08)) {
            isActivated = true
        }
        feedbackTask = Task { @MainActor in
            do {
                try await Task.sleep(for: .milliseconds(120))
            } catch {
                return
            }
            guard !Task.isCancelled else { return }
            withAnimation(.easeOut(duration: 0.12)) {
                isActivated = false
            }
            feedbackTask = nil
        }
    }

    private func cancelFeedback() {
        feedbackTask?.cancel()
        feedbackTask = nil
        isActivated = false
    }
}

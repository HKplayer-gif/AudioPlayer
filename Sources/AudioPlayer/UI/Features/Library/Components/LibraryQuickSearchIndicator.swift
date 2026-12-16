import SwiftUI

struct LibraryQuickSearchIndicator: View {
    let isActive: Bool

    @ViewBuilder
    var body: some View {
        if isActive {
            GlowText("Search Active")
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize()
        }
    }
}

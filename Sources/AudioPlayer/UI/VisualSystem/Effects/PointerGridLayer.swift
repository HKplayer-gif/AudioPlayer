import SwiftUI

struct PointerGridLayer: View {
    let isActive: Bool
    @Bindable var model: PointerEffectsModel

    var body: some View {
        ZStack {
            GeometryReader { geometry in
                CursorGridBackground(location: model.location, color: .white)
                    .opacity(model.isVisible ? 1 : 0)
                    .animation(.easeOut(duration: 0.12), value: model.isVisible)
                    .frame(width: geometry.size.width, height: geometry.size.height)
            }
            .allowsHitTesting(false)

            PointerEventCaptureView(
                isActive: isActive,
                onMove: handlePointerMove,
                onClick: handlePointerClick,
                onExit: fadePointerEffects
            )
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .allowsHitTesting(false)
        }
        .onChange(of: isActive) { _, active in
            if !active {
                fadePointerEffects()
                model.clickBursts.removeAll()
            }
        }
        .onDisappear {
            model.reset()
        }
        .accessibilityHidden(true)
    }

    private func handlePointerMove(_ point: CGPoint) {

        guard
            !model.isVisible
                || (model.location.map { hypot($0.x - point.x, $0.y - point.y) >= 1.25 } ?? true)
        else {
            return
        }
        model.location = point
        if !model.isVisible {
            withAnimation(.easeOut(duration: 0.12)) {
                model.isVisible = true
            }
        }

    }

    private func fadePointerEffects() {
        guard model.isVisible || model.location != nil else { return }
        let fadingLocation = model.location
        withAnimation(.easeOut(duration: 0.12)) {
            model.isVisible = false
        }
        model.scheduleFadeClear(for: fadingLocation)
    }

    private func handlePointerClick(_ point: CGPoint) {
        let burst = ClickSparkBurst(position: point)
        model.clickBursts.append(burst)
        model.scheduleBurstRemoval(burst)
    }
}

import SwiftUI

struct PointerGlowLayer: View {
    @Environment(AppController.self) private var appController
    @Environment(\.visualStyleContext) private var visualStyle
    @Bindable var model: PointerEffectsModel

    var body: some View {

        GeometryReader { geometry in
            ZStack {
                if let location = model.location {
                    Circle()
                        .fill(
                            RadialGradient(
                                colors: [
                                    Color(rgbHex: visualStyle.theme.spotlightColorHex).opacity(
                                        0.19),
                                    Color(rgbHex: visualStyle.theme.spotlightColorHex).opacity(
                                        0.085),
                                    Color(rgbHex: visualStyle.theme.spotlightColorHex).opacity(
                                        0.025),
                                    .clear,
                                ],
                                center: .center,
                                startRadius: 0,
                                endRadius: 148
                            )
                        )
                        .frame(width: 296, height: 296)
                        .position(x: location.x, y: location.y)
                        .opacity(model.isVisible ? 1 : 0)
                        .animation(.easeOut(duration: 0.12), value: model.isVisible)
                }
                ClickSparkOverlay(
                    bursts: model.clickBursts,
                    isActive: appController.isVisualWorkAllowed
                )
            }
            .frame(width: geometry.size.width, height: geometry.size.height)
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)

    }
}

import SwiftUI
import AppKit

enum VinylArtwork {
    static let baseDisc: NSImage? = load("vinyl-base-disc")
    static let staticHighlight: NSImage? = load("vinyl-static-highlight")

    private static func load(_ name: String) -> NSImage? {
        guard let url = Bundle.module.url(forResource: name, withExtension: "svg"),
              let image = NSImage(contentsOf: url) else {
            NSLog("Audio Player: unable to load vinyl artwork %@.svg", name)
            return nil
        }
        image.isTemplate = false
        return image
    }
}

struct VinylRecordView: View {
    let diameter: CGFloat

    var body: some View {
        Group {
            if let image = VinylArtwork.baseDisc {
                Image(nsImage: image)
                    .resizable()
                    .interpolation(.high)
                    .shadow(color: Color(red: 0.39, green: 0.39, blue: 0.59).opacity(0.30), radius: 9)
            } else {
                fallbackDisc
            }
        }
        .frame(width: diameter, height: diameter)
        .accessibilityHidden(true)
    }

    private var fallbackDisc: some View {
        ZStack {
            Circle().fill(Color(red: 0.025, green: 0.025, blue: 0.08))
            ForEach(0..<15, id: \.self) { index in
                Circle()
                    .stroke(Color.white.opacity(index.isMultiple(of: 3) ? 0.13 : 0.055),
                            lineWidth: index.isMultiple(of: 3) ? 1.0 : 0.65)
                    .padding(10 + CGFloat(index) * 7)
            }
        }
    }
}

struct VinylStaticHighlightView: View {
    let diameter: CGFloat

    var body: some View {
        Group {
            if let image = VinylArtwork.staticHighlight {
                Image(nsImage: image)
                    .resizable()
                    .interpolation(.high)
            }
        }
        .frame(width: diameter, height: diameter)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

struct VinylCenterLabelView: View {
    let coverImage: NSImage?

    var body: some View {
        ZStack {
            Circle()
                .fill(Color.black.opacity(0.48))
                .frame(width: 70, height: 70)
                .blur(radius: 2)

            if let coverImage {
                Image(nsImage: coverImage)
                    .resizable()
                    .scaledToFill()
                    .frame(width: 64, height: 64)
                    .clipShape(Circle())
            } else {
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [Color(red: 0.12, green: 0.12, blue: 0.25),
                                     Color(red: 0.015, green: 0.015, blue: 0.07)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 64, height: 64)
                    .overlay {
                        GlowText("AP")
                            .font(.system(size: 12, weight: .bold, design: .rounded))
                            .tracking(1.2)
                            .foregroundStyle(.white.opacity(0.82))
                    }
            }

            Circle()
                .stroke(Color.white.opacity(0.42), lineWidth: 0.8)
                .frame(width: 64, height: 64)

            Circle()
                .fill(Color(red: 0.86, green: 0.87, blue: 0.91))
                .overlay(Circle().stroke(Color.black.opacity(0.55), lineWidth: 0.55))
                .frame(width: 3.5, height: 3.5)
        }
        .frame(width: 74, height: 74)
        .accessibilityHidden(true)
    }
}


struct VinylRecordBorderBeam: ViewModifier {
    @Environment(AppController.self) private var appController
    let isEnabled: Bool
    let tint: Color

    @State private var rotation: Double = 0

    func body(content: Content) -> some View {
        content
            .overlay {
                if isEnabled && appController.isVisualWorkAllowed {
                    Circle()
                        .stroke(
                        AngularGradient(
                            gradient: Gradient(stops: [
                                .init(color: .clear, location: 0.00),
                                .init(color: .clear, location: 0.35),
                                .init(color: tint.opacity(0.30), location: 0.43),
                                .init(color: .white.opacity(0.72), location: 0.48),
                                .init(color: tint.opacity(0.26), location: 0.53),
                                .init(color: .clear, location: 0.62),
                                .init(color: .clear, location: 1.00)
                            ]),
                            center: .center,
                            startAngle: .degrees(rotation),
                            endAngle: .degrees(rotation + 360)
                        ),
                        lineWidth: 1.5
                    )
                    .shadow(color: tint.opacity(0.38), radius: 4)
                    .opacity(isEnabled ? 0.90 : 0)
                    .allowsHitTesting(false)
                }
            }
            .onAppear(perform: startIfNeeded)
            .onChange(of: isEnabled) { _, enabled in
                if enabled && appController.isVisualWorkAllowed {
                    startIfNeeded()
                } else {
                    rotation = 0
                }
            }
            .onChange(of: appController.isVisualWorkAllowed) { _, active in
                if active && isEnabled {
                    startIfNeeded()
                } else {
                    rotation = 0
                }
            }
    }

    private func startIfNeeded() {
        guard isEnabled, appController.isVisualWorkAllowed else { return }
        rotation = 0
        withAnimation(.linear(duration: 10).repeatForever(autoreverses: false)) {
            rotation = 360
        }
    }
}

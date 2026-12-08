import SwiftUI
import AppKit

struct VinylTurntableView: View {
    let coverImage: NSImage?
    let playbackState: Player.PlaybackState
    let playbackPosition: TimeInterval
    let isApplicationActive: Bool

    private var isSpinning: Bool {
        isApplicationActive && playbackState == .playing
    }

    private var rotationAngle: Double {
        // Keep the angle unwrapped. Modulo/normalized angles can make SwiftUI
        // interpolate across the 180° boundary in the opposite direction.
        playbackPosition * 75.0
    }

    private var tonearmAngle: Double {
        switch playbackState {
        case .playing:
            return 0
        case .paused, .stopped:
            return -38
        }
    }

    private var stateLabel: String {
        switch playbackState {
        case .playing:
            return "PLAYING"
        case .paused:
            return "PAUSED"
        case .stopped:
            return "STOPPED"
        }
    }

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 20)
                .fill(
                    LinearGradient(
                        colors: [
                            Color(red: 0.19, green: 0.20, blue: 0.22),
                            Color(red: 0.08, green: 0.09, blue: 0.11)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )

            RoundedRectangle(cornerRadius: 20)
                .stroke(Color.white.opacity(0.10), lineWidth: 1)

            Circle()
                .fill(Color.black.opacity(0.32))
                .frame(width: 270, height: 270)
                .position(x: 145, y: 148)

            VinylRecordView(coverImage: coverImage)
                .modifier(ContinuousRotationEffect(degrees: rotationAngle))
                .animation(
                    isSpinning ? .linear(duration: 0.1) : nil,
                    value: rotationAngle
                )
                .position(x: 145, y: 148)

            VinylTonearmView()
                .frame(width: 140, height: 180)
                .rotationEffect(
                    .degrees(tonearmAngle),
                    anchor: .topTrailing
                )
                .animation(
                    isApplicationActive
                        ? .easeInOut(duration: 0.30)
                        : nil,
                    value: tonearmAngle
                )
                .position(x: 235, y: 125)

            Circle()
                .fill(playbackState == .playing ? Color.green : Color.gray)
                .frame(width: 6, height: 6)
                .position(x: 330, y: 274)
        }
        .frame(width: 360, height: 300)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Vinyl turntable")
        .accessibilityValue(stateLabel.capitalized)
    }
}

private struct VinylRecordView: View {
    let coverImage: NSImage?

    var body: some View {
        ZStack {
            Circle()
                .fill(
                    RadialGradient(
                        colors: [
                            Color(red: 0.19, green: 0.19, blue: 0.20),
                            Color(red: 0.055, green: 0.055, blue: 0.06)
                        ],
                        center: .center,
                        startRadius: 8,
                        endRadius: 126
                    )
                )

            ForEach(0..<15, id: \.self) { index in
                Circle()
                    .stroke(
                        Color.white.opacity(index.isMultiple(of: 3) ? 0.13 : 0.055),
                        lineWidth: index.isMultiple(of: 3) ? 1.0 : 0.65
                    )
                    .padding(10 + CGFloat(index) * 7)
            }

            Circle()
                .fill(Color.black.opacity(0.60))
                .frame(width: 116, height: 116)

            if let coverImage {
                Image(nsImage: coverImage)
                    .resizable()
                    .scaledToFill()
                    .frame(width: 104, height: 104)
                    .clipShape(Circle())
            } else {
                ZStack {
                    Circle()
                        .fill(
                            LinearGradient(
                                colors: [
                                    Color(red: 0.42, green: 0.35, blue: 0.29),
                                    Color(red: 0.15, green: 0.14, blue: 0.13)
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )

                    Text("AUDIO\nPLAYER")
                        .font(.system(size: 10, weight: .bold, design: .rounded))
                        .tracking(1)
                        .multilineTextAlignment(.center)
                        .foregroundStyle(.white.opacity(0.85))
                }
                .frame(width: 104, height: 104)
                .clipShape(Circle())
            }

            Circle()
                .stroke(Color.white.opacity(0.35), lineWidth: 1)
                .frame(width: 104, height: 104)

            Circle()
                .fill(Color(red: 0.80, green: 0.80, blue: 0.78))
                .frame(width: 6, height: 6)
        }
        .frame(width: 250, height: 250)
        .overlay {
            Circle()
                .stroke(Color.white.opacity(0.12), lineWidth: 1)
        }
    }
}

private struct VinylTonearmView: View {
    var body: some View {
        ZStack {
            Path { path in
                path.move(to: CGPoint(x: 130, y: 14))
                path.addLine(to: CGPoint(x: 64, y: 135))
            }
            .stroke(
                LinearGradient(
                    colors: [
                        Color(red: 0.90, green: 0.90, blue: 0.87),
                        Color(red: 0.42, green: 0.43, blue: 0.44)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                ),
                style: StrokeStyle(lineWidth: 7, lineCap: .round)
            )

            Circle()
                .fill(Color(red: 0.72, green: 0.73, blue: 0.72))
                .frame(width: 25, height: 25)
                .overlay {
                    Circle()
                        .stroke(Color.white.opacity(0.45), lineWidth: 1)
                }
                .position(x: 130, y: 14)

            RoundedRectangle(cornerRadius: 3)
                .fill(Color(red: 0.16, green: 0.17, blue: 0.18))
                .frame(width: 25, height: 12)
                .rotationEffect(.degrees(-28))
                .position(x: 64, y: 135)

            Capsule()
                .fill(Color(red: 0.82, green: 0.82, blue: 0.78))
                .frame(width: 3, height: 11)
                .position(x: 64, y: 145)
        }
        .frame(width: 140, height: 180)
    }
}

/// Animates an unwrapped scalar angle rather than SwiftUI's normalized Angle.
/// This avoids shortest-path interpolation reversing direction at 180°/360°.
private struct ContinuousRotationEffect: GeometryEffect {
    var degrees: Double

    var animatableData: Double {
        get { degrees }
        set { degrees = newValue }
    }

    func effectValue(size: CGSize) -> ProjectionTransform {
        let radians = degrees * .pi / 180.0
        let transform = CGAffineTransform(translationX: size.width / 2, y: size.height / 2)
            .rotated(by: radians)
            .translatedBy(x: -size.width / 2, y: -size.height / 2)
        return ProjectionTransform(transform)
    }
}

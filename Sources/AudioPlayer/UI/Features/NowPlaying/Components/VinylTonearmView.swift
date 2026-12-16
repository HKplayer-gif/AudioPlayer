import SwiftUI

struct VinylTonearmView: View {
    var body: some View {
        Canvas { context, _ in
            context.drawLayer { layer in
                layer.addFilter(.shadow(color: .black.opacity(0.30), radius: 3, x: 2, y: 4))

                // Bearing housing and metal spindle.
                let bearing = Path(ellipseIn: CGRect(x: 67, y: 12, width: 36, height: 36))
                layer.fill(bearing, with: .color(Color(red: 0.20, green: 0.20, blue: 0.20)))
                layer.stroke(bearing, with: .color(Color(red: 0.40, green: 0.40, blue: 0.40)), lineWidth: 2)
                let spindle = Path(ellipseIn: CGRect(x: 75, y: 20, width: 20, height: 20))
                layer.fill(
                    spindle,
                    with: .linearGradient(
                        Gradient(colors: [Color(red: 0.62, green: 0.62, blue: 0.62), .white, Color(red: 0.46, green: 0.46, blue: 0.46)]),
                        startPoint: CGPoint(x: 75, y: 20),
                        endPoint: CGPoint(x: 95, y: 20)
                    )
                )

                let counterweight = Path(roundedRect: CGRect(x: 78, y: 8, width: 14, height: 10), cornerRadius: 2)
                layer.fill(counterweight, with: .color(Color(red: 0.26, green: 0.26, blue: 0.26)))

                var arm = Path()
                arm.move(to: CGPoint(x: 85, y: 40))
                arm.addCurve(
                    to: CGPoint(x: 65, y: 90),
                    control1: CGPoint(x: 85, y: 65),
                    control2: CGPoint(x: 75, y: 75)
                )
                arm.addLine(to: CGPoint(x: 42, y: 125))
                layer.stroke(
                    arm,
                    with: .linearGradient(
                        Gradient(colors: [Color(red: 0.62, green: 0.62, blue: 0.62), Color(red: 0.96, green: 0.96, blue: 0.96), Color(red: 0.46, green: 0.46, blue: 0.46)]),
                        startPoint: CGPoint(x: 85, y: 40),
                        endPoint: CGPoint(x: 42, y: 125)
                    ),
                    style: StrokeStyle(lineWidth: 5, lineCap: .round, lineJoin: .round)
                )

                // Headshell and stylus: local SVG coordinates translated to (42, 125), rotated 33°.
                layer.translateBy(x: 42, y: 125)
                layer.rotate(by: .degrees(33))
                let headshell = Path(roundedRect: CGRect(x: -6, y: 0, width: 12, height: 22), cornerRadius: 2)
                layer.fill(headshell, with: .color(Color(red: 0.13, green: 0.13, blue: 0.13)))
                var grip = Path()
                grip.move(to: CGPoint(x: 6, y: 8))
                grip.addLine(to: CGPoint(x: 14, y: 12))
                layer.stroke(grip, with: .color(Color(red: 0.74, green: 0.74, blue: 0.74)), style: StrokeStyle(lineWidth: 2, lineCap: .round))
                var stylus = Path()
                stylus.move(to: CGPoint(x: -2, y: 22))
                stylus.addLine(to: CGPoint(x: 2, y: 22))
                stylus.addLine(to: CGPoint(x: 0, y: 27))
                stylus.closeSubpath()
                layer.fill(stylus, with: .color(Color(red: 0.90, green: 0.22, blue: 0.21)))
            }
        }
        .frame(width: 120, height: 160)
        .accessibilityHidden(true)
    }
}

/// Animates an unwrapped scalar angle rather than SwiftUI's normalized Angle.
/// This avoids shortest-path interpolation reversing direction at 180°/360°.
struct ContinuousRotationEffect: GeometryEffect {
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

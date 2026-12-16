import SwiftUI

struct ClickSparkOverlay: View {
    let bursts: [ClickSparkBurst]
    let isActive: Bool

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 60.0, paused: !isActive || bursts.isEmpty)) { timeline in
            Canvas { context, _ in
                let now = timeline.date
                for burst in bursts {
                    let age = now.timeIntervalSince(burst.timestamp)
                    guard age >= 0, age < 0.5 else { continue }
                    let progress = min(1, age / 0.5)
                    let eased = 1 - pow(1 - progress, 3)
                    let fadePhase = min(max((progress - 0.55) / 0.45, 0), 1)
                    let fade = 1 - fadePhase * fadePhase * (3 - 2 * fadePhase)

                    // Eight radial sparks with individually varied reach and length.
                    // This follows ClickSpark's default line burst, 360° spread,
                    // 30 pt radius and 500 ms ease-out timing.
                    for index in 0..<8 {
                        let base = Double(index) * (.pi / 4)
                        let jitter = sin(Double(index) * 17.31 + Double(burst.timestamp.timeIntervalSinceReferenceDate)) * 0.075
                        let angle = base + jitter
                        let reach = 30 * (0.82 + 0.22 * sin(Double(index) * 9.7 + 1.2)) * eased
                        let length = 14 * pow(1 - progress, 1.6)
                        let direction = CGVector(dx: cos(angle), dy: sin(angle))
                        let start = CGPoint(x: burst.position.x + direction.dx * reach,
                                            y: burst.position.y + direction.dy * reach)
                        let end = CGPoint(x: start.x + direction.dx * length,
                                          y: start.y + direction.dy * length)
                        var ray = Path()
                        ray.move(to: start)
                        ray.addLine(to: end)
                        context.drawLayer { glow in
                            glow.addFilter(.shadow(color: .white.opacity(0.42 * fade), radius: 3.5 * fade))
                            glow.stroke(ray, with: .color(.white.opacity(0.28 * fade)),
                                        style: StrokeStyle(lineWidth: 4.5 * fade, lineCap: .round))
                        }
                        context.stroke(ray, with: .color(.white.opacity(fade)),
                                       style: StrokeStyle(lineWidth: 1.8 * fade, lineCap: .round))
                    }
                    let coreRadius = 1.8 * fade
                    let core = CGRect(x: burst.position.x - coreRadius, y: burst.position.y - coreRadius,
                                      width: coreRadius * 2, height: coreRadius * 2)
                    context.fill(Path(ellipseIn: core), with: .color(.white.opacity(0.9 * fade)))
                }
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

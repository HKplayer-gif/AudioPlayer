import SwiftUI

struct CursorGridBackground: View {
    let location: CGPoint?
    let color: Color

    var body: some View {
        Canvas { context, size in

            guard let location,
                size.width.isFinite, size.height.isFinite,
                location.x.isFinite, location.y.isFinite,
                size.width > 0, size.height > 0
            else { return }
            let cell: CGFloat = 36  // 1.5× the previous 24 pt cell.
            let centerColumn = Int(location.x / cell)
            let centerRow = Int(location.y / cell)
            let maxColumn = max(0, Int(ceil(size.width / cell)))
            let maxRow = max(0, Int(ceil(size.height / cell)))
            let firstColumn = max(0, centerColumn - 4)
            let lastColumn = min(maxColumn, centerColumn + 4)
            let firstRow = max(0, centerRow - 4)
            let lastRow = min(maxRow, centerRow + 4)

            // Pointer coordinates can be outside this Canvas (the grid is reused
            // by differently sized surfaces). Never construct a closed range
            // whose lower bound exceeds its upper bound.
            guard firstColumn <= lastColumn, firstRow <= lastRow else { return }
            let columnRange = firstColumn...lastColumn
            let rowRange = firstRow...lastRow

            for row in rowRange {
                for column in columnRange {
                    let rect = CGRect(
                        x: CGFloat(column) * cell + 2,
                        y: CGFloat(row) * cell + 2,
                        width: cell - 4,
                        height: cell - 4
                    )
                    let center = CGPoint(x: rect.midX, y: rect.midY)
                    let deltaX = center.x - location.x
                    let deltaY = center.y - location.y
                    let distanceSquared = deltaX * deltaX + deltaY * deltaY
                    let radiusSquared: CGFloat = 154 * 154
                    guard distanceSquared < radiusSquared else { continue }
                    let strength = max(0, 1 - sqrt(distanceSquared / radiusSquared))
                    guard strength > 0.025 else { continue }
                    let square = Path(roundedRect: rect, cornerRadius: 2.5)
                    context.fill(square, with: .color(color.opacity(0.055 * strength)))
                    context.stroke(
                        square,
                        with: .color(color.opacity(0.22 * strength * strength)),
                        lineWidth: 0.7
                    )
                }
            }

        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

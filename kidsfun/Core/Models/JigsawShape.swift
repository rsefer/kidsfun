import SwiftUI

/// How one side of a jigsaw piece is cut.
nonisolated enum JigsawEdge: Equatable, Sendable {
    case flat, tab, blank

    /// What the neighboring piece has on the shared side: a tab fits a blank.
    var mating: JigsawEdge {
        switch self {
        case .flat: .flat
        case .tab: .blank
        case .blank: .tab
        }
    }
}

/// The four sides of a piece, clockwise from the top.
nonisolated struct JigsawEdges: Equatable, Sendable {
    var top, right, bottom, left: JigsawEdge

    /// The cuts for a piece of a 2×2 puzzle. Outer sides are flat; each seam has a tab on one side and a blank on the
    /// other, alternating along the picture so it doesn't look like a grid.
    static func piece(row: Int, column: Int) -> JigsawEdges {
        let seamAcross: JigsawEdge = column % 2 == 0 ? .tab : .blank  // the seam between rows, in this column
        let seamAlong: JigsawEdge = row % 2 == 0 ? .tab : .blank  // the seam between columns, in this row
        return JigsawEdges(
            top: row == 1 ? seamAcross.mating : .flat,
            right: column == 0 ? seamAlong : .flat,
            bottom: row == 0 ? seamAcross : .flat,
            left: column == 1 ? seamAlong.mating : .flat
        )
    }
}

/// A classic jigsaw piece: a rectangle with a round-headed knob pushed out of (tab) or into (blank) its sides. The shape
/// fills a frame that is the piece's cell grown by `padding(unit:)` on every side, so tabs have room to stick out.
nonisolated struct JigsawShape: Shape {
    let edges: JigsawEdges
    /// The knob's size: the shorter side of the cell.
    let unit: CGFloat
    var cornerRadius: CGFloat = 12

    /// How far a tab reaches past the cell.
    static func padding(unit: CGFloat) -> CGFloat { unit * depth }
    private static let depth: CGFloat = 0.25

    func path(in rect: CGRect) -> Path {
        let pad = Self.padding(unit: unit)
        let cell = rect.insetBy(dx: pad, dy: pad)
        let corners = [
            CGPoint(x: cell.minX, y: cell.minY), CGPoint(x: cell.maxX, y: cell.minY),
            CGPoint(x: cell.maxX, y: cell.maxY), CGPoint(x: cell.minX, y: cell.maxY),
        ]
        // Going clockwise: along the side, and which way is out.
        let directions = [CGVector(dx: 1, dy: 0), CGVector(dx: 0, dy: 1), CGVector(dx: -1, dy: 0), CGVector(dx: 0, dy: -1)]
        let sides = [edges.top, edges.right, edges.bottom, edges.left]
        // A corner is rounded when both sides meeting there are flat.
        let rounded = (0..<4).map { sides[($0 + 3) % 4] == .flat && sides[$0] == .flat }
        let radius = min(cornerRadius, cell.width / 2, cell.height / 2)

        var path = Path()
        for side in 0..<4 {
            let start = corners[side]
            let end = corners[(side + 1) % 4]
            let along = directions[side]
            // Walking clockwise on screen, out is to the left of the direction of travel.
            let outward = CGVector(dx: along.dy, dy: -along.dx)
            let length = hypot(end.x - start.x, end.y - start.y)

            func point(_ distance: CGFloat, _ height: CGFloat) -> CGPoint {
                CGPoint(
                    x: start.x + along.dx * distance + outward.dx * height,
                    y: start.y + along.dy * distance + outward.dy * height
                )
            }

            let from = rounded[side] ? radius : 0
            let to = length - (rounded[(side + 1) % 4] ? radius : 0)
            if side == 0 {
                path.move(to: point(from, 0))
            }
            switch sides[side] {
            case .flat:
                path.addLine(to: point(to, 0))
            case .tab, .blank:
                let sign: CGFloat = sides[side] == .tab ? 1 : -1
                // Knob coordinates run 0...1 across `unit`, centered on the side; heights are in units too.
                func knob(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
                    point((length - unit) / 2 + x * unit, y * unit * sign)
                }
                path.addLine(to: knob(0.38, 0))
                path.addCurve(to: knob(0.43, 0.08), control1: knob(0.44, 0.01), control2: knob(0.45, 0.05))
                path.addCurve(to: knob(0.50, 0.25), control1: knob(0.36, 0.14), control2: knob(0.40, 0.25))
                path.addCurve(to: knob(0.57, 0.08), control1: knob(0.60, 0.25), control2: knob(0.64, 0.14))
                path.addCurve(to: knob(0.62, 0), control1: knob(0.55, 0.05), control2: knob(0.56, 0.01))
                path.addLine(to: point(to, 0))
            }
            if rounded[(side + 1) % 4] {
                let nextAlong = directions[(side + 1) % 4]
                path.addQuadCurve(
                    to: CGPoint(x: end.x + nextAlong.dx * radius, y: end.y + nextAlong.dy * radius),
                    control: end
                )
            }
        }
        path.closeSubpath()
        return path
    }
}

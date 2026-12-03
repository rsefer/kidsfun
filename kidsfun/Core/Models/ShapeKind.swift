import SwiftUI

/// The shapes the Shapes game teaches, each with its own soft color.
nonisolated enum ShapeKind: String, CaseIterable, Identifiable, Hashable, Sendable {
    case circle, square, triangle, rectangle, star, heart, oval, diamond

    var id: String { rawValue }

    /// The word shown and spoken.
    var name: String { rawValue }

    var color: Color {
        switch self {
        case .circle: Color(red: 0.88, green: 0.25, blue: 0.25)
        case .square: Color(red: 0.25, green: 0.52, blue: 0.90)
        case .triangle: Color(red: 0.30, green: 0.68, blue: 0.35)
        case .rectangle: Color(red: 0.97, green: 0.60, blue: 0.20)
        case .star: Color(red: 0.98, green: 0.78, blue: 0.20)
        case .heart: Color(red: 0.97, green: 0.50, blue: 0.68)
        case .oval: Color(red: 0.58, green: 0.36, blue: 0.80)
        case .diamond: Color(red: 0.20, green: 0.70, blue: 0.75)
        }
    }
}

/// One round of "Find the shape": a target and a few different shapes to choose from (the target is always among them).
nonisolated struct ShapeRound: Equatable {
    let target: ShapeKind
    let choices: [ShapeKind]

    /// - Parameter choiceCount: how many shapes to show, including the target (clamped to what's available).
    static func make(target: ShapeKind, choiceCount: Int, using generator: inout some RandomNumberGenerator) -> ShapeRound {
        let extras = ShapeKind.allCases.filter { $0 != target }.shuffled(using: &generator).prefix(max(choiceCount - 1, 0))
        return ShapeRound(target: target, choices: ([target] + extras).shuffled(using: &generator))
    }

    static func make(target: ShapeKind, choiceCount: Int) -> ShapeRound {
        var generator = SystemRandomNumberGenerator()
        return make(target: target, choiceCount: choiceCount, using: &generator)
    }
}

/// A shape's outline, drawn to fill (most of) whatever square it's given.
nonisolated struct ShapeOutline: Shape {
    let kind: ShapeKind

    func path(in rect: CGRect) -> Path {
        func point(_ x: Double, _ y: Double) -> CGPoint {
            CGPoint(x: rect.minX + x * rect.width, y: rect.minY + y * rect.height)
        }
        func frame(_ x: Double, _ y: Double, _ width: Double, _ height: Double) -> CGRect {
            CGRect(x: rect.minX + x * rect.width, y: rect.minY + y * rect.height, width: width * rect.width, height: height * rect.height)
        }
        func polygon(_ points: [CGPoint]) -> Path {
            Path { path in
                path.addLines(points)
                path.closeSubpath()
            }
        }

        switch kind {
        case .circle:
            return Path(ellipseIn: frame(0.1, 0.1, 0.8, 0.8))
        case .oval:
            return Path(ellipseIn: frame(0.05, 0.25, 0.9, 0.5))
        case .square:
            return Path(roundedRect: frame(0.15, 0.15, 0.7, 0.7), cornerRadius: rect.width * 0.04)
        case .rectangle:
            return Path(roundedRect: frame(0.05, 0.25, 0.9, 0.5), cornerRadius: rect.width * 0.04)
        case .triangle:
            return polygon([point(0.5, 0.12), point(0.92, 0.85), point(0.08, 0.85)])
        case .diamond:
            return polygon([point(0.5, 0.05), point(0.9, 0.5), point(0.5, 0.95), point(0.1, 0.5)])
        case .star:
            let center = (x: 0.5, y: 0.55)
            return polygon((0..<10).map { index in
                let radius = index.isMultiple(of: 2) ? 0.46 : 0.19
                let angle = Double(index) * .pi / 5 - .pi / 2
                return point(center.x + radius * cos(angle), center.y + radius * sin(angle))
            })
        case .heart:
            var path = Path()
            path.move(to: point(0.5, 0.88))
            path.addCurve(to: point(0.08, 0.38), control1: point(0.28, 0.72), control2: point(0.08, 0.58))
            path.addCurve(to: point(0.5, 0.28), control1: point(0.08, 0.14), control2: point(0.40, 0.10))
            path.addCurve(to: point(0.92, 0.38), control1: point(0.60, 0.10), control2: point(0.92, 0.14))
            path.addCurve(to: point(0.5, 0.88), control1: point(0.92, 0.58), control2: point(0.72, 0.72))
            path.closeSubpath()
            return path
        }
    }
}

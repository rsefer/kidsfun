import SwiftUI

/// The parts of the body the Body Parts game asks about.
nonisolated enum BodyPart: String, CaseIterable, Identifiable, Hashable, Sendable {
    case hair, head, ears, eyes, nose, mouth, tummy, arms, hands, legs, knees, feet

    var id: String { rawValue }

    /// The word shown and spoken.
    var name: String { rawValue }

    /// Whether there are two of them ("eyes"), which changes how it's talked about.
    var isPlural: Bool {
        switch self {
        case .ears, .eyes, .arms, .hands, .legs, .knees, .feet: true
        default: false
        }
    }

    /// Whether tapping `tapped` is a right answer when this part is asked for: knees and feet are part of the legs,
    /// hands part of the arms, and everything on the face is part of the head.
    func accepts(_ tapped: BodyPart) -> Bool {
        if self == tapped { return true }
        return switch self {
        case .legs: tapped == .knees || tapped == .feet
        case .arms: tapped == .hands
        case .head: [.hair, .ears, .eyes, .nose, .mouth].contains(tapped)
        default: false
        }
    }

    /// "Touch your nose".
    var prompt: String { "Touch your \(name)" }

    /// What a wrong tap says: "That's your hair" / "Those are your ears".
    var tapped: String { isPlural ? "Those are your \(name)" : "That's your \(name)" }

    /// The color the part is drawn in: gentle and friendly rather than realistic.
    var color: Color {
        switch self {
        case .hair: Color(red: 0.55, green: 0.36, blue: 0.24)
        case .head, .ears, .arms, .hands, .legs, .feet: Color(red: 0.96, green: 0.80, blue: 0.62)
        case .eyes: .white
        case .nose, .knees: Color(red: 0.90, green: 0.66, blue: 0.50)
        case .mouth: Color(red: 0.88, green: 0.36, blue: 0.40)
        case .tummy: Color(red: 0.36, green: 0.68, blue: 0.72)
        }
    }
}

/// How a region of the figure is shaped.
nonisolated enum BodyShape: Equatable, Sendable {
    case ellipse, capsule, smile
}

/// One drawn piece of the figure. Coordinates are in units of the figure's width, so a circle is as tall as it is wide.
nonisolated struct BodyRegion: Identifiable, Equatable, Sendable {
    let id: Int
    let part: BodyPart
    let shape: BodyShape
    let center: CGPoint
    let size: CGSize
}

/// A friendly cartoon child, as a list of regions in drawing order (later ones sit on top and take taps first).
nonisolated enum BodyFigure {
    /// The figure's extent in the same units: one wide, a little under two tall.
    static let size = CGSize(width: 1, height: 1.85)

    static let regions: [BodyRegion] = {
        let layout: [(BodyPart, BodyShape, Double, Double, Double, Double)] = [
            (.ears, .ellipse, 0.23, 0.40, 0.10, 0.15),
            (.ears, .ellipse, 0.77, 0.40, 0.10, 0.15),
            (.hair, .ellipse, 0.50, 0.30, 0.58, 0.46),
            (.head, .ellipse, 0.50, 0.38, 0.50, 0.48),
            (.tummy, .capsule, 0.50, 0.96, 0.46, 0.64),
            (.arms, .capsule, 0.19, 0.95, 0.14, 0.56),
            (.arms, .capsule, 0.81, 0.95, 0.14, 0.56),
            (.legs, .capsule, 0.39, 1.50, 0.17, 0.48),
            (.legs, .capsule, 0.61, 1.50, 0.17, 0.48),
            (.hands, .ellipse, 0.19, 1.27, 0.15, 0.15),
            (.hands, .ellipse, 0.81, 1.27, 0.15, 0.15),
            (.feet, .ellipse, 0.36, 1.78, 0.22, 0.09),
            (.feet, .ellipse, 0.64, 1.78, 0.22, 0.09),
            (.knees, .ellipse, 0.39, 1.52, 0.10, 0.10),
            (.knees, .ellipse, 0.61, 1.52, 0.10, 0.10),
            (.eyes, .ellipse, 0.40, 0.37, 0.10, 0.12),
            (.eyes, .ellipse, 0.60, 0.37, 0.10, 0.12),
            (.nose, .ellipse, 0.50, 0.46, 0.07, 0.06),
            (.mouth, .smile, 0.50, 0.53, 0.20, 0.08),
        ]
        return layout.enumerated().map { index, item in
            BodyRegion(id: index, part: item.0, shape: item.1, center: CGPoint(x: item.2, y: item.3), size: CGSize(width: item.4, height: item.5))
        }
    }()

    /// The region a tap at `point` (in points, with the figure `scale` points wide per unit) means. Regions too small to
    /// touch comfortably count as at least `minimumTarget` points across and the nearest such region wins; otherwise the
    /// topmost region under the finger does.
    static func region(at point: CGPoint, scale: CGFloat, minimumTarget: CGFloat) -> BodyRegion? {
        func distance(to region: BodyRegion, minimum: CGFloat) -> CGFloat {
            let halfWidth = max(region.size.width * scale, minimum) / 2
            let halfHeight = max(region.size.height * scale, minimum) / 2
            return hypot((point.x - region.center.x * scale) / halfWidth, (point.y - region.center.y * scale) / halfHeight)
        }
        let small = regions.filter { min($0.size.width, $0.size.height) * scale < minimumTarget }
        let nearestSmall = small
            .map { (region: $0, distance: distance(to: $0, minimum: minimumTarget)) }
            .filter { $0.distance <= 1 }
            .min { $0.distance < $1.distance }
        if let nearestSmall { return nearestSmall.region }
        return regions.last { distance(to: $0, minimum: 0) <= 1 }
    }

    static func regions(of part: BodyPart) -> [BodyRegion] {
        regions.filter { $0.part == part }
    }
}

/// A region's outline, filling the frame it's given.
nonisolated struct BodyRegionOutline: Shape {
    let shape: BodyShape

    func path(in rect: CGRect) -> Path {
        switch shape {
        case .ellipse:
            return Path(ellipseIn: rect)
        case .capsule:
            return Path(roundedRect: rect, cornerRadius: min(rect.width, rect.height) / 2)
        case .smile:
            // The lower half of an ellipse: a simple smile.
            var path = Path()
            path.move(to: CGPoint(x: rect.minX, y: rect.minY))
            path.addCurve(
                to: CGPoint(x: rect.maxX, y: rect.minY),
                control1: CGPoint(x: rect.minX + rect.width * 0.1, y: rect.maxY * 1.25 - rect.minY * 0.25),
                control2: CGPoint(x: rect.maxX - rect.width * 0.1, y: rect.maxY * 1.25 - rect.minY * 0.25)
            )
            path.closeSubpath()
            return path
        }
    }
}

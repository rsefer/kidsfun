import CoreGraphics
import Foundation

/// One pen stroke of a glyph, in a unit square (0…1, y pointing down), with the maths for following it with a finger.
nonisolated struct TraceStroke: Equatable, Sendable {
    let points: [CGPoint]
    /// Distance along the stroke at each point.
    private let cumulative: [Double]

    init(points rawPoints: [CGPoint]) {
        var points: [CGPoint] = []
        for point in rawPoints where points.last != point {
            points.append(point)
        }
        self.points = points
        var distance = 0.0
        var cumulative = [0.0]
        for (a, b) in zip(points, points.dropFirst()) {
            distance += hypot(b.x - a.x, b.y - a.y)
            cumulative.append(distance)
        }
        self.cumulative = cumulative
    }

    var start: CGPoint { points[0] }
    var length: Double { cumulative.last ?? 0 }

    /// Far enough along that the stroke counts as finished (a little short of the end is fine for small fingers).
    func isComplete(_ progress: Double) -> Bool {
        progress >= length - min(0.08, length * 0.15)
    }

    /// Moves `progress` (distance along the stroke) forward if `touch` is on the stroke just ahead of it. Touches off
    /// the stroke, or far ahead of where the child has got to, change nothing — there is no way to fail.
    func advance(from progress: Double, touch: CGPoint, tolerance: Double = 0.09, lookahead: Double = 0.3) -> Double {
        let lower = max(progress - 0.05, 0)
        let upper = min(progress + lookahead, length)
        var best = progress
        for index in 0..<max(points.count - 1, 0) {
            let a = points[index], b = points[index + 1]
            let segmentStart = cumulative[index]
            let segmentLength = cumulative[index + 1] - segmentStart
            guard segmentLength > 0, segmentStart + segmentLength >= lower, segmentStart <= upper else { continue }
            let dx = b.x - a.x, dy = b.y - a.y
            let t = min(max(((touch.x - a.x) * dx + (touch.y - a.y) * dy) / (segmentLength * segmentLength), 0), 1)
            let nearest = CGPoint(x: a.x + t * dx, y: a.y + t * dy)
            let arc = segmentStart + t * segmentLength
            if hypot(touch.x - nearest.x, touch.y - nearest.y) <= tolerance, arc <= upper, arc > best {
                best = arc
            }
        }
        return best
    }
}

/// A letter or number to trace: its character and the strokes to draw it, in writing order.
nonisolated struct TraceGlyph: Identifiable, Equatable, Sendable {
    let character: Character
    let strokes: [TraceStroke]

    var id: Character { character }

    /// How the glyph is read aloud: a letter's name, or a number's word.
    var spokenName: String {
        if let digit = character.wholeNumberValue {
            return CountingRound.word(for: digit)
        }
        return AlphabetIndex.spokenName(of: character)
    }

    var isNumber: Bool { character.isNumber }

    static let all: [TraceGlyph] = GlyphData.characters.compactMap { character in
        GlyphData.strokes[character].map { TraceGlyph(character: character, strokes: $0.map(TraceStroke.init(points:))) }
    }
}

/// Hand-drawn single-line skeletons for A–Z, a–z and 0–9, in a unit square. Arcs run `from`→`to` in degrees
/// (0° = right, 90° = down, so angles increase clockwise on screen).
nonisolated private enum GlyphData {
    static let characters = Array("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789")

    private static let l = 0.15, r = 0.85, t = 0.05, b = 0.95
    /// Lowercase guide lines: top of tall letters, top of short ones (x-height), the baseline and the bottom of tails.
    private static let asc = 0.05, xh = 0.32, base = 0.75, desc = 0.97, mid = 0.535

    private static func pts(_ values: (Double, Double)...) -> [CGPoint] {
        values.map { CGPoint(x: $0.0, y: $0.1) }
    }

    private static func arc(_ cx: Double, _ cy: Double, _ rx: Double, _ ry: Double, from: Double, to: Double) -> [CGPoint] {
        let steps = max(8, Int(abs(to - from) / 12))
        return (0...steps).map { step in
            let degrees = from + (to - from) * Double(step) / Double(steps)
            let radians = degrees * .pi / 180
            return CGPoint(x: cx + rx * cos(radians), y: cy + ry * sin(radians))
        }
    }

    private static func bowl(top: Double, bottom: Double, left: Double = 0.15, right: Double = 0.78) -> [CGPoint] {
        // A "D"-shaped bump from the top-left, round the right, back to the left at `bottom`.
        let height = bottom - top
        let radiusX = right - (left + 0.3)
        return pts((left, top), (left + 0.3, top))
            + arc(left + 0.3, top + height / 2, radiusX, height / 2, from: 270, to: 450)
            + pts((left, bottom))
    }

    static let strokes: [Character: [[CGPoint]]] = [
        "A": [pts((0.5, t), (l, b)), pts((0.5, t), (r, b)), pts((0.28, 0.65), (0.72, 0.65))],
        "B": [pts((l, t), (l, b)), bowl(top: t, bottom: 0.5), bowl(top: 0.5, bottom: b)],
        "C": [arc(0.55, 0.5, 0.4, 0.45, from: 325, to: 35)],
        "D": [pts((l, t), (l, b)), bowl(top: t, bottom: b, right: 0.85)],
        "E": [pts((r, t), (l, t), (l, b), (r, b)), pts((l, 0.5), (0.7, 0.5))],
        "F": [pts((r, t), (l, t), (l, b)), pts((l, 0.5), (0.7, 0.5))],
        "G": [arc(0.5, 0.5, 0.4, 0.45, from: 325, to: 25) + pts((0.86, 0.55), (0.58, 0.55))],
        "H": [pts((l, t), (l, b)), pts((r, t), (r, b)), pts((l, 0.5), (r, 0.5))],
        "I": [pts((0.5, t), (0.5, b)), pts((0.3, t), (0.7, t)), pts((0.3, b), (0.7, b))],
        "J": [pts((0.65, t), (0.65, 0.7)) + arc(0.4, 0.7, 0.25, 0.25, from: 0, to: 160)],
        "K": [pts((l, t), (l, b)), pts((r, t), (l, 0.58)), pts((0.35, 0.45), (r, b))],
        "L": [pts((l, t), (l, b), (r, b))],
        "M": [pts((l, b), (l, t), (0.5, 0.6), (r, t), (r, b))],
        "N": [pts((l, b), (l, t), (r, b), (r, t))],
        "O": [arc(0.5, 0.5, 0.38, 0.45, from: 270, to: -90)],
        "P": [pts((l, t), (l, b)), bowl(top: t, bottom: 0.52)],
        "Q": [arc(0.5, 0.5, 0.38, 0.45, from: 270, to: -90), pts((0.55, 0.65), (r, b))],
        "R": [pts((l, t), (l, b)), bowl(top: t, bottom: 0.52), pts((0.45, 0.52), (r, b))],
        "S": [arc(0.5, 0.275, 0.3, 0.225, from: 330, to: 90) + arc(0.5, 0.725, 0.3, 0.225, from: 270, to: 510)],
        "T": [pts((l, t), (r, t)), pts((0.5, t), (0.5, b))],
        "U": [pts((l, t), (l, 0.65)) + arc(0.5, 0.65, 0.35, 0.3, from: 180, to: 0) + pts((r, t))],
        "V": [pts((l, t), (0.5, b), (r, t))],
        "W": [pts((l, t), (0.3, b), (0.5, 0.3), (0.7, b), (r, t))],
        "X": [pts((l, t), (r, b)), pts((r, t), (l, b))],
        "Y": [pts((l, t), (0.5, 0.5)), pts((r, t), (0.5, 0.5)), pts((0.5, 0.5), (0.5, b))],
        "Z": [pts((l, t), (r, t), (l, b), (r, b))],
        "a": [arc(0.45, mid, 0.27, 0.215, from: 315, to: -45), pts((0.72, xh), (0.72, base))],
        "b": [pts((0.28, asc), (0.28, base)), arc(0.52, mid, 0.24, 0.215, from: 180, to: 540)],
        "c": [arc(0.55, mid, 0.27, 0.215, from: 320, to: 40)],
        "d": [arc(0.45, mid, 0.27, 0.215, from: 315, to: -45), pts((0.72, asc), (0.72, base))],
        "e": [pts((0.18, mid)) + arc(0.5, mid, 0.32, 0.215, from: 0, to: -320)],
        "f": [arc(0.65, 0.25, 0.2, 0.2, from: 330, to: 180) + pts((0.45, base)), pts((0.22, xh), (0.72, xh))],
        "g": [arc(0.45, mid, 0.27, 0.215, from: 315, to: -45), pts((0.72, xh), (0.72, 0.8)) + arc(0.47, 0.8, 0.25, 0.17, from: 0, to: 150)],
        "h": [pts((0.25, asc), (0.25, base)), arc(0.5, 0.52, 0.25, 0.2, from: 180, to: 360) + pts((0.75, base))],
        "i": [pts((0.5, xh), (0.5, base)), pts((0.5, 0.12), (0.5, 0.16))],
        "j": [pts((0.55, xh), (0.55, 0.8)) + arc(0.3, 0.8, 0.25, 0.17, from: 0, to: 150), pts((0.55, 0.12), (0.55, 0.16))],
        "k": [pts((0.25, asc), (0.25, base)), pts((0.72, xh), (0.25, 0.6)), pts((0.4, 0.5), (0.75, base))],
        "l": [pts((0.5, asc), (0.5, base))],
        "m": [pts((0.15, xh), (0.15, base)), arc(0.325, 0.5, 0.175, 0.18, from: 180, to: 360) + pts((0.5, base)), arc(0.675, 0.5, 0.175, 0.18, from: 180, to: 360) + pts((0.85, base))],
        "n": [pts((0.25, xh), (0.25, base)), arc(0.5, 0.52, 0.25, 0.2, from: 180, to: 360) + pts((0.75, base))],
        "o": [arc(0.5, mid, 0.3, 0.215, from: 270, to: -90)],
        "p": [pts((0.28, xh), (0.28, desc)), arc(0.52, mid, 0.24, 0.215, from: 180, to: 540)],
        "q": [arc(0.45, mid, 0.27, 0.215, from: 315, to: -45), pts((0.72, xh), (0.72, desc))],
        "r": [pts((0.3, xh), (0.3, base)), arc(0.58, 0.52, 0.28, 0.2, from: 180, to: 300)],
        "s": [arc(0.5, 0.428, 0.25, 0.108, from: 330, to: 90) + arc(0.5, 0.642, 0.25, 0.108, from: 270, to: 510)],
        "t": [pts((0.45, 0.12)) + pts((0.45, 0.65)) + arc(0.65, 0.65, 0.2, 0.1, from: 180, to: 30), pts((0.2, xh), (0.72, xh))],
        "u": [pts((0.25, xh), (0.25, 0.58)) + arc(0.5, 0.58, 0.25, 0.17, from: 180, to: 0), pts((0.75, xh), (0.75, base))],
        "v": [pts((0.2, xh), (0.5, base), (0.8, xh))],
        "w": [pts((0.12, xh), (0.3, base), (0.5, 0.45), (0.7, base), (0.88, xh))],
        "x": [pts((0.2, xh), (0.8, base)), pts((0.8, xh), (0.2, base))],
        "y": [pts((0.2, xh), (0.5, base)), pts((0.8, xh), (0.3, desc))],
        "z": [pts((0.2, xh), (0.8, xh), (0.2, base), (0.8, base))],
        "0": [arc(0.5, 0.5, 0.32, 0.45, from: 270, to: -90)],
        "1": [pts((0.32, 0.22), (0.55, t), (0.55, b))],
        "2": [arc(0.5, 0.3, 0.32, 0.25, from: 190, to: 405) + pts((l, b), (r, b))],
        "3": [arc(0.48, 0.275, 0.3, 0.225, from: 210, to: 450) + arc(0.48, 0.725, 0.34, 0.225, from: 270, to: 510)],
        "4": [pts((0.65, t), (0.12, 0.7), (0.88, 0.7)), pts((0.65, t), (0.65, b))],
        "5": [pts((0.78, t), (0.3, t), (0.25, 0.47)) + arc(0.48, 0.67, 0.35, 0.28, from: 250, to: 510)],
        "6": [pts((0.7, 0.08), (0.52, 0.12), (0.36, 0.25), (0.27, 0.45), (0.23, 0.68)) + arc(0.5, 0.68, 0.27, 0.27, from: 180, to: -180)],
        "7": [pts((l, t), (r, t), (0.4, b))],
        "8": [arc(0.5, 0.275, 0.28, 0.225, from: 270, to: -90), arc(0.5, 0.725, 0.33, 0.225, from: 270, to: -90)],
        "9": [arc(0.5, 0.32, 0.27, 0.27, from: 0, to: -360) + pts((0.77, 0.32), (0.72, 0.6), (0.58, 0.85), (0.4, 0.94), (0.27, 0.92))],
    ]
}

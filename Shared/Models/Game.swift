import SwiftUI

/// The games on the Games tab. Add a case, then fill in each switch below.
nonisolated enum Game: CaseIterable, Identifiable {
    case sayTheName
    case peekaboo
    case findThe
    case abcs
    case colors
    case shapes
    case bodyParts
    case counting
    case puzzles
    case tracing

    var id: String { String(describing: self) }

    var title: LocalizedStringResource {
        switch self {
        case .sayTheName: "Say the Name"
        case .peekaboo: "Peekaboo"
        case .findThe: "Find the…"
        case .abcs: "ABCs"
        case .colors: "Colors"
        case .shapes: "Shapes"
        case .bodyParts: "Body Parts"
        case .counting: "Counting"
        case .puzzles: "Puzzles"
        case .tracing: "Tracing"
        }
    }

    var systemImage: String {
        switch self {
        case .sayTheName: "speaker.wave.2.fill"
        case .peekaboo: "eyes"
        case .findThe: "magnifyingglass"
        case .abcs: "textformat.abc"
        case .colors: "paintpalette.fill"
        case .shapes: "square.on.circle.fill"
        case .bodyParts: "figure.arms.open"
        case .counting: "123.rectangle.fill"
        case .puzzles: "puzzlepiece.fill"
        case .tracing: "scribble.variable"
        }
    }

    var tint: Color {
        switch self {
        case .sayTheName: .teal
        case .peekaboo: .indigo
        case .findThe: .mint
        case .abcs: .pink
        case .colors: .green
        case .shapes: .red
        case .bodyParts: .brown
        case .counting: .orange
        case .puzzles: .purple
        case .tracing: .blue
        }
    }

    var category: GameCategory {
        switch self {
        case .sayTheName, .peekaboo, .findThe, .puzzles: .pictures
        case .abcs, .counting, .tracing: .lettersAndNumbers
        case .colors, .shapes: .colorsAndShapes
        case .bodyParts: .myBody
        }
    }
}

/// The headings the Games tab groups its games under.
nonisolated enum GameCategory: CaseIterable, Identifiable {
    case pictures
    case lettersAndNumbers
    case colorsAndShapes
    case myBody

    var id: Self { self }

    var title: String {
        switch self {
        case .pictures: String(localized: "Pictures")
        case .lettersAndNumbers: String(localized: "Letters & Numbers")
        case .colorsAndShapes: String(localized: "Colors & Shapes")
        case .myBody: String(localized: "My Body")
        }
    }

    /// The games under this heading, in display order.
    var games: [Game] { Game.allCases.filter { $0.category == self } }
}

import SwiftUI

/// The colors the Colors game teaches. Each is clear and distinct but a touch softer than pure primaries.
nonisolated enum GameColor: String, CaseIterable, Identifiable, Hashable, Sendable {
    case red, orange, yellow, green, blue, purple, pink, brown, black, white

    var id: String { rawValue }

    /// The word shown and spoken.
    var name: String { rawValue.capitalized }

    var color: Color {
        switch self {
        case .red: Color(red: 0.88, green: 0.25, blue: 0.25)
        case .orange: Color(red: 0.97, green: 0.60, blue: 0.20)
        case .yellow: Color(red: 0.98, green: 0.84, blue: 0.25)
        case .green: Color(red: 0.30, green: 0.68, blue: 0.35)
        case .blue: Color(red: 0.25, green: 0.52, blue: 0.90)
        case .purple: Color(red: 0.58, green: 0.36, blue: 0.80)
        case .pink: Color(red: 0.97, green: 0.60, blue: 0.75)
        case .brown: Color(red: 0.55, green: 0.38, blue: 0.25)
        case .black: Color(red: 0.12, green: 0.12, blue: 0.14)
        case .white: .white
        }
    }
}

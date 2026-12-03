import SwiftUI

/// The games on the Games tab. Add a case, then fill in each switch below.
enum Game: CaseIterable, Identifiable {
    case sayTheName
    case peekaboo
    case findThe
    case abcs
    case colors
    case counting

    var id: String { String(describing: self) }

    var title: LocalizedStringResource {
        switch self {
        case .sayTheName: "Say the Name"
        case .peekaboo: "Peekaboo"
        case .findThe: "Find the…"
        case .abcs: "ABCs"
        case .colors: "Colors"
        case .counting: "Counting"
        }
    }

    var systemImage: String {
        switch self {
        case .sayTheName: "speaker.wave.2.fill"
        case .peekaboo: "eyes"
        case .findThe: "magnifyingglass"
        case .abcs: "textformat.abc"
        case .colors: "paintpalette.fill"
        case .counting: "123.rectangle.fill"
        }
    }

    var tint: Color {
        switch self {
        case .sayTheName: .teal
        case .peekaboo: .indigo
        case .findThe: .mint
        case .abcs: .pink
        case .colors: .green
        case .counting: .orange
        }
    }

    @MainActor @ViewBuilder
    func makeView() -> some View {
        switch self {
        case .sayTheName: SubjectGameHost { SayTheNameGame(subjects: $0) }
        case .peekaboo: SubjectGameHost { PeekabooGame(subjects: $0) }
        case .findThe: SubjectGameHost { FindTheGame(subjects: $0) }
        case .abcs: SubjectGameHost { AlphabetGame(subjects: $0) }
        case .colors: ColorsGame()
        case .counting: CountingGame()
        }
    }
}

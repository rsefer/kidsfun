import SwiftUI

extension Game {
    @MainActor @ViewBuilder
    func makeView() -> some View {
        switch self {
        case .sayTheName: SubjectGameHost { SayTheNameGame(subjects: $0) }
        case .peekaboo: SubjectGameHost { PeekabooGame(subjects: $0) }
        case .findThe: SubjectGameHost { FindTheGame(subjects: $0) }
        case .abcs: SubjectGameHost { AlphabetGame(subjects: $0) }
        case .colors: ColorsGame()
        case .shapes: ShapesGame()
        case .bodyParts: BodyPartsGame()
        case .counting: CountingGame()
        case .puzzles: SubjectGameHost { PuzzleGame(subjects: $0.filter { !$0.plainBackdrop }) }
        case .tracing: TracingGame()
        }
    }
}

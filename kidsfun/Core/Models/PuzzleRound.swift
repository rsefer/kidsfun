import Foundation

/// A piece of a 2×2 picture: which subject it comes from and where it sits.
nonisolated struct PuzzlePiece: Hashable, Identifiable, Sendable {
    let subject: Subject
    let row: Int
    let column: Int

    var id: String { "\(subject.id)-\(row)-\(column)" }
}

/// One round of the picture puzzle: a 2×2 picture with one piece missing, and several pieces to choose from. The wrong
/// pieces each come from a different picture, so none fits by accident.
nonisolated struct PuzzleRound: Equatable {
    static let size = 2
    static let choiceCount = 4

    let subject: Subject
    let missing: PuzzlePiece
    let choices: [PuzzlePiece]
    /// The color of the square behind each choice's number, in the same order as `choices`. No color repeats.
    let badgeColors: [GameColor]

    /// Plain, easy-to-name colors for the number squares.
    static let badgePalette: [GameColor] = [.red, .orange, .yellow, .green, .blue, .purple]

    static func make(subject: Subject, from subjects: [Subject], using generator: inout some RandomNumberGenerator) -> PuzzleRound {
        let row = Int.random(in: 0..<size, using: &generator)
        let column = Int.random(in: 0..<size, using: &generator)
        let missing = PuzzlePiece(subject: subject, row: row, column: column)
        var decoys = subjects.filter { $0 != subject }.shuffled(using: &generator).prefix(choiceCount - 1)
            .map { PuzzlePiece(subject: $0, row: row, column: column) }
        if decoys.isEmpty { decoys = [PuzzlePiece(subject: subject, row: row, column: (column + 1) % size)] }
        let choices = ([missing] + decoys).shuffled(using: &generator)
        let badgeColors = Array(badgePalette.shuffled(using: &generator).prefix(choices.count))
        return PuzzleRound(subject: subject, missing: missing, choices: choices, badgeColors: badgeColors)
    }

    static func make(subject: Subject, from subjects: [Subject]) -> PuzzleRound {
        var generator = SystemRandomNumberGenerator()
        return make(subject: subject, from: subjects, using: &generator)
    }
}

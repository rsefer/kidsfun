import Foundation

/// A piece of a 2×2 picture: which subject it comes from and where it sits.
nonisolated struct PuzzlePiece: Hashable, Identifiable, Sendable {
    let subject: Subject
    let row: Int
    let column: Int

    var id: String { "\(subject.id)-\(row)-\(column)" }
}

/// One round of the picture puzzle: a 2×2 picture with one piece missing, and two pieces to choose from. The wrong
/// piece comes from a different picture, so it never fits by accident.
nonisolated struct PuzzleRound: Equatable {
    static let size = 2

    let subject: Subject
    let missing: PuzzlePiece
    let choices: [PuzzlePiece]

    static func make(subject: Subject, from subjects: [Subject], using generator: inout some RandomNumberGenerator) -> PuzzleRound {
        let row = Int.random(in: 0..<size, using: &generator)
        let column = Int.random(in: 0..<size, using: &generator)
        let missing = PuzzlePiece(subject: subject, row: row, column: column)
        let decoy = subjects.filter { $0 != subject }.randomElement(using: &generator) ?? subject
        let wrong = PuzzlePiece(subject: decoy, row: row, column: column)
        return PuzzleRound(subject: subject, missing: missing, choices: [missing, wrong].shuffled(using: &generator))
    }

    static func make(subject: Subject, from subjects: [Subject]) -> PuzzleRound {
        var generator = SystemRandomNumberGenerator()
        return make(subject: subject, from: subjects, using: &generator)
    }
}

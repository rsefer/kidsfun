import Testing
@testable import KidsFun

struct PuzzleRoundTests {
    private let subjects = ["Lion", "Tiger", "Zebra"].map { Subject(name: $0, articles: [$0]) }

    @Test func offersTheMissingPieceAndAMatchingShapedDecoyFromAnotherPicture() {
        for seed in UInt64(1)...40 {
            var generator = SeededGenerator(seed: seed)
            let round = PuzzleRound.make(subject: subjects[0], from: subjects, using: &generator)
            #expect(round.choices.count == 2)
            #expect(round.choices.contains(round.missing))
            let decoy = round.choices.first { $0 != round.missing }
            #expect(decoy?.subject != subjects[0])
            #expect(decoy?.row == round.missing.row)
            #expect(decoy?.column == round.missing.column)
            #expect((0..<PuzzleRound.size).contains(round.missing.row))
            #expect((0..<PuzzleRound.size).contains(round.missing.column))
        }
    }

    @Test func missingPieceMovesAround() {
        var seen: Set<String> = []
        for seed in UInt64(1)...60 {
            var generator = SeededGenerator(seed: seed)
            let round = PuzzleRound.make(subject: subjects[0], from: subjects, using: &generator)
            seen.insert("\(round.missing.row)\(round.missing.column)")
        }
        #expect(seen.count == 4)
    }
}

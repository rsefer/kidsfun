import Testing
@testable import KidsFun

struct PuzzleRoundTests {
    private let subjects = ["Lion", "Tiger", "Zebra", "Bear", "Fox"].map { Subject(name: $0, articles: [$0]) }

    @Test func offersTheMissingPieceAndMatchingShapedDecoysFromOtherPictures() {
        for seed in UInt64(1)...40 {
            var generator = SeededGenerator(seed: seed)
            let round = PuzzleRound.make(subject: subjects[0], from: subjects, using: &generator)
            #expect(round.choices.count >= 4)
            #expect(round.choices.contains(round.missing))
            let decoys = round.choices.filter { $0 != round.missing }
            #expect(Set(decoys.map(\.subject)).count == decoys.count)
            for decoy in decoys {
                #expect(decoy.subject != subjects[0])
                #expect(decoy.row == round.missing.row)
                #expect(decoy.column == round.missing.column)
            }
            #expect((0..<PuzzleRound.size).contains(round.missing.row))
            #expect((0..<PuzzleRound.size).contains(round.missing.column))
        }
    }

    @Test func eachChoiceGetsItsOwnBadgeColorInRandomOrder() {
        var firstColors: Set<GameColor> = []
        for seed in UInt64(1)...60 {
            var generator = SeededGenerator(seed: seed)
            let round = PuzzleRound.make(subject: subjects[0], from: subjects, using: &generator)
            #expect(round.badgeColors.count == round.choices.count)
            #expect(Set(round.badgeColors).count == round.badgeColors.count)
            #expect(round.badgeColors.allSatisfy(PuzzleRound.badgePalette.contains))
            firstColors.insert(round.badgeColors[0])
        }
        #expect(firstColors.count > 1)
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

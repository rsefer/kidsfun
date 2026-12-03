import Testing
@testable import KidsFun

struct FindTheRoundTests {
    private let subjects = ["Lion", "Tiger", "Zebra", "Hippo", "Panda"].map { Subject(name: $0, articles: [$0]) }

    @Test func roundAlwaysContainsTheTargetOnceWithDistinctChoices() {
        for seed in UInt64(1)...40 {
            var generator = SeededGenerator(seed: seed)
            let round = FindTheRound.make(target: subjects[2], from: subjects, choiceCount: 3, using: &generator)
            #expect(round.choices.count == 3)
            #expect(round.choices.filter { $0 == subjects[2] }.count == 1)
            #expect(Set(round.choices).count == 3)
        }
    }

    @Test func choiceCountIsClampedToWhatIsAvailable() {
        var generator = SeededGenerator(seed: 1)
        let round = FindTheRound.make(target: subjects[0], from: Array(subjects.prefix(2)), choiceCount: 3, using: &generator)
        #expect(round.choices.count == 2)
    }

    @Test func targetPositionVaries() {
        var positions: Set<Int> = []
        for seed in UInt64(1)...40 {
            var generator = SeededGenerator(seed: seed)
            let round = FindTheRound.make(target: subjects[0], from: subjects, choiceCount: 3, using: &generator)
            positions.insert(round.choices.firstIndex(of: subjects[0])!)
        }
        #expect(positions.count == 3)
    }
}

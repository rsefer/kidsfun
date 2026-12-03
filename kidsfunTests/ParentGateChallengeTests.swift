import Testing
@testable import KidsFun

struct ParentGateChallengeTests {
    @Test func offersFourDistinctPositiveChoicesIncludingTheAnswer() {
        for seed in UInt64(1)...200 {
            var generator = SeededGenerator(seed: seed)
            let challenge = ParentGateChallenge.random(using: &generator)
            #expect(challenge.choices.count == 4)
            #expect(Set(challenge.choices).count == 4)
            #expect(challenge.choices.contains(challenge.answer))
            #expect(challenge.choices.allSatisfy { $0 > 0 })
            #expect(challenge.answer >= 10, "too hard for a toddler to guess by counting")
        }
    }

    @Test func onlyTheSumIsCorrect() {
        var generator = SeededGenerator(seed: 4)
        let challenge = ParentGateChallenge.random(using: &generator)
        #expect(challenge.isCorrect(challenge.left + challenge.right))
        #expect(challenge.choices.filter(challenge.isCorrect).count == 1)
        #expect(challenge.question == "What is \(challenge.left) + \(challenge.right)?")
    }
}

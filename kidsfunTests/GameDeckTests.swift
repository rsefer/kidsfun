import Testing
@testable import KidsFun

struct GameDeckTests {
    @Test func dealsEveryItemOnceBeforeRepeating() {
        var generator = SeededGenerator(seed: 2)
        var deck = GameDeck(Array(1...6))
        let firstRound = (0..<6).compactMap { _ in deck.next(using: &generator) }
        #expect(Set(firstRound) == Set(1...6))
        let secondRound = (0..<6).compactMap { _ in deck.next(using: &generator) }
        #expect(Set(secondRound) == Set(1...6))
    }

    @Test func neverRepeatsAnItemBackToBack() {
        for seed in UInt64(1)...50 {
            var generator = SeededGenerator(seed: seed)
            var deck = GameDeck(["a", "b", "c"])
            let dealt = (0..<60).compactMap { _ in deck.next(using: &generator) }
            #expect(zip(dealt, dealt.dropFirst()).allSatisfy { $0 != $1 })
        }
    }

    @Test func emptyAndSingleDecksAreSafe() {
        var empty = GameDeck<Int>([])
        #expect(empty.next() == nil)
        var single = GameDeck([7])
        #expect(single.next() == 7)
        #expect(single.next() == 7)
    }

    @Test func spokenNamesDropStops() {
        #expect(Subject(name: "T. rex", articles: ["Tyrannosaurus"]).spokenName == "T rex")
        #expect(Subject(name: "Lion", articles: ["Lion"]).spokenName == "Lion")
    }
}

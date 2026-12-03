import Testing
@testable import KidsFun

struct CountingRoundTests {
    @Test func everyNumberInRangeHasAWord() {
        for number in CountingRound.range {
            #expect(CountingRound.word(for: number).allSatisfy { $0.isLetter })
        }
    }

    @Test func itemNamesPluralizeCorrectly() {
        #expect(CountingRound(count: 1, item: .star).summary == "one star")
        #expect(CountingRound(count: 3, item: .star).summary == "three stars")
        #expect(CountingRound(count: 2, item: .leaf).summary == "two leaves")
        #expect(CountingRound(count: 4, item: .fish).summary == "four fish")
    }

    @Test func deckCoversOneToTen() {
        var generator = SeededGenerator(seed: 9)
        var deck = GameDeck(Array(CountingRound.range))
        let counts = (0..<10).compactMap { _ in deck.next(using: &generator) }
        #expect(Set(counts) == Set(1...10))
    }
}

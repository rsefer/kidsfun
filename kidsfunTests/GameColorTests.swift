import Testing
@testable import KidsFun

struct GameColorTests {
    @Test func colorNamesAreUniqueAndCapitalized() {
        let names = GameColor.allCases.map(\.name)
        #expect(Set(names).count == names.count)
        #expect(names.allSatisfy { $0.first?.isUppercase == true })
    }

    @Test func deckShowsEveryColorBeforeRepeating() {
        var generator = SeededGenerator(seed: 5)
        var deck = GameDeck(GameColor.allCases)
        let round = (0..<GameColor.allCases.count).compactMap { _ in deck.next(using: &generator) }
        #expect(Set(round) == Set(GameColor.allCases))
    }
}

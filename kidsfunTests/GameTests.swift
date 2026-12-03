import Testing
@testable import KidsFun

struct GameTests {
    @Test func everyGameIsInExactlyOneCategory() {
        let grouped = GameCategory.allCases.flatMap(\.games)
        #expect(grouped.count == Game.allCases.count)
        #expect(Set(grouped) == Set(Game.allCases))
    }

    @Test func noCategoryIsEmpty() {
        #expect(GameCategory.allCases.allSatisfy { !$0.games.isEmpty })
    }
}

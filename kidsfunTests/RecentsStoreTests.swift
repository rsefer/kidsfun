import Foundation
import Testing
@testable import KidsFun

struct RecentsStoreTests {
    private func makeStore() -> RecentsStore {
        let name = "RecentsStoreTests-\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: name)!
        defaults.removePersistentDomain(forName: name)
        return RecentsStore(defaults: defaults)
    }

    @Test func newestComesFirstWithoutRepeats() {
        let store = makeStore()
        store.record(.game(.shapes))
        store.record(.game(.colors))
        store.record(.game(.shapes))
        #expect(store.destinations == [.game(.shapes), .game(.colors)])
    }

    @Test func keepsOnlyTheMostRecent() {
        let store = makeStore()
        for game in Game.allCases { store.record(.game(game)) }
        #expect(store.destinations.count == min(Game.allCases.count, RecentsStore.limit))
        #expect(store.destinations.first == .game(Game.allCases.last!))
    }

    @Test func remembersSlideshowsToo() throws {
        let store = makeStore()
        let category = try #require(PhotoCategory.all.first)
        let subject = try #require(category.subjects.first)
        store.record(.subject(subject))
        store.record(.category(category))
        #expect(store.destinations == [.category(category), .subject(subject)])
    }

    @Test func startsEmpty() {
        #expect(makeStore().destinations.isEmpty)
    }
}

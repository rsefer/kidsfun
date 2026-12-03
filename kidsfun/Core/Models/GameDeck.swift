import Foundation

/// Deals items in a random order, shuffling again only once every one has been shown, so a child sees all of
/// them before any repeats (and never the same one twice in a row).
nonisolated struct GameDeck<Element: Hashable> {
    private let items: [Element]
    private var queue: [Element] = []
    private var last: Element?

    init(_ items: [Element]) {
        self.items = items
    }

    mutating func next(using generator: inout some RandomNumberGenerator) -> Element? {
        guard !items.isEmpty else { return nil }
        if queue.isEmpty {
            queue = items.shuffled(using: &generator)
            // The next card to deal is `queue.last`; don't let a reshuffle repeat the previous one.
            if items.count > 1, queue.last == last {
                queue.swapAt(0, queue.count - 1)
            }
        }
        let item = queue.removeLast()
        last = item
        return item
    }

    mutating func next() -> Element? {
        var generator = SystemRandomNumberGenerator()
        return next(using: &generator)
    }
}

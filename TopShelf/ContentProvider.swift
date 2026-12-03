import TVServices

/// The Apple TV home screen's Top Shelf: rows of cards that open the app straight to something: what was viewed
/// recently, each game, and each photo category.
final class ContentProvider: TVTopShelfContentProvider {
    /// Where a card's picture comes from.
    private struct Card {
        let destination: DeepLink.Destination
        let title: String
        let image: URL?
    }

    override func loadTopShelfContent() async -> (any TVTopShelfContent)? {
        let recents = RecentsStore().destinations
        let categories = PhotoCategory.all

        // Subjects with their photos fetched; games use bundled pictures, and a category borrows its first few subjects'.
        let recentSubjects = recents.compactMap { destination -> Subject? in
            if case .subject(let subject) = destination { subject } else { nil }
        }
        let coverCandidates = categories.flatMap { $0.subjects.prefix(3) }
        let photos = (try? await WikipediaClient.shared.leadImages(for: recentSubjects + coverCandidates)) ?? [:]

        func card(for destination: DeepLink.Destination) -> Card {
            switch destination {
            case .subject(let subject):
                Card(destination: destination, title: subject.name, image: photos[subject.id])
            case .category(let category):
                Card(destination: destination, title: category.title, image: category.subjects.lazy.compactMap { photos[$0.id] }.first)
            case .game(let game):
                Card(
                    destination: destination, title: String(localized: game.title),
                    image: Bundle.main.url(forResource: "card-\(game.id)", withExtension: "png")
                )
            }
        }

        let rows: [(title: String, destinations: [DeepLink.Destination])] = [
            (String(localized: "Recently Viewed"), recents),
            (String(localized: "Games"), Game.allCases.map(DeepLink.Destination.game)),
            (String(localized: "Photos"), categories.map(DeepLink.Destination.category)),
        ]
        let sections = rows.compactMap { row -> TVTopShelfItemCollection<TVTopShelfSectionedItem>? in
            let items = row.destinations.map(card(for:)).compactMap(makeItem)
            guard !items.isEmpty else { return nil }
            let section = TVTopShelfItemCollection(items: items)
            section.title = row.title
            return section
        }
        return sections.isEmpty ? nil : TVTopShelfSectionedContent(sections: sections)
    }

    private func makeItem(_ card: Card) -> TVTopShelfSectionedItem? {
        guard let image = card.image else { return nil }
        let item = TVTopShelfSectionedItem(identifier: card.destination.url.absoluteString)
        item.title = card.title
        item.imageShape = .hdtv
        item.setImageURL(image, for: [.screenScale1x, .screenScale2x])
        let action = TVTopShelfAction(url: card.destination.url)
        item.displayAction = action
        item.playAction = action
        return item
    }
}

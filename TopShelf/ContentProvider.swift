import TVServices

/// The Apple TV home screen's Top Shelf: a row per category of the app, each card opening that slideshow.
final class ContentProvider: TVTopShelfContentProvider {
    override func loadTopShelfContent() async -> (any TVTopShelfContent)? {
        let categories = PhotoCategory.all
        guard let leadImages = try? await WikipediaClient.shared.leadImages(for: categories.flatMap(\.subjects)) else {
            return nil
        }

        let sections = categories.compactMap { category -> TVTopShelfItemCollection<TVTopShelfSectionedItem>? in
            let items = category.subjects.compactMap { subject -> TVTopShelfSectionedItem? in
                guard let imageURL = leadImages[subject.id] else { return nil }
                let item = TVTopShelfSectionedItem(identifier: subject.id)
                item.title = subject.name
                item.imageShape = .hdtv
                item.setImageURL(imageURL, for: [.screenScale1x, .screenScale2x])
                let action = TVTopShelfAction(url: DeepLink.url(for: subject))
                item.displayAction = action
                item.playAction = action
                return item
            }
            guard !items.isEmpty else { return nil }
            let section = TVTopShelfItemCollection(items: items)
            section.title = category.title
            return section
        }
        return sections.isEmpty ? nil : TVTopShelfSectionedContent(sections: sections)
    }
}

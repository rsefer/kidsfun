import Foundation

/// Something with a Wikipedia article and a slideshow: an animal, a dinosaur, ...
nonisolated struct Subject: Identifiable, Hashable, Sendable {
    let name: String
    /// Wikipedia article titles. The first supplies the card's lead photo (unless `leadFile` is set); all of them
    /// feed the slideshow (unless `commonsCategories` is set).
    let articles: [String]
    /// Lowercased words a photo's file name or description must contain to count as showing this subject.
    /// Wikipedia articles also carry fossils, relatives and diagrams; this keeps the slideshow on topic.
    let keywords: [String]
    let style: PhotoStyle
    /// Wikimedia Commons categories ("Triceratops life restorations") that feed the slideshow instead of the
    /// articles' own pictures, when a curated source gives better slides.
    let commonsCategories: [String]
    /// Commons file title ("File:Trexg.jpg") for the card's lead picture, replacing the article's lead photo.
    let leadFile: String?
    /// Commons file title for the picture games use in place of the lead photo, when the lead photo (artwork on a plain
    /// background, say) makes a poor game picture.
    let gameFile: String?
    /// The lead photo is mostly one flat color (planets against black space), so cutting it into puzzle pieces
    /// makes pieces that all look alike.
    let plainBackdrop: Bool
    /// Short, kid-friendly facts. When there are any, slides show one as their main caption instead of the photo's.
    let funFacts: [String]

    init(
        name: String,
        articles: [String],
        keywords: [String]? = nil,
        style: PhotoStyle = .photographs,
        commonsCategories: [String] = [],
        leadFile: String? = nil,
        gameFile: String? = nil,
        plainBackdrop: Bool = false,
        funFacts: [String] = []
    ) {
        self.name = name
        self.articles = articles
        self.keywords = keywords ?? [name.lowercased()]
        self.style = style
        self.commonsCategories = commonsCategories
        self.leadFile = leadFile
        self.gameFile = gameFile
        self.plainBackdrop = plainBackdrop
        self.funFacts = funFacts
    }

    var id: String { name }
    var leadArticle: String { articles[0] }

    /// Whether the subject's name or any of its article titles contains the query, ignoring case and diacritics.
    func matches(_ query: String) -> Bool {
        name.localizedStandardContains(query) || articles.contains { $0.localizedStandardContains(query) }
    }
}

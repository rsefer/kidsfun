import Foundation

/// `seferkidsfun://subject/<id>`, `…://category/<title>` and `…://game/<id>` open that slideshow or game. Top Shelf items
/// use them, and the recently viewed list is stored as them.
nonisolated enum DeepLink {
    static let scheme = "seferkidsfun"

    /// Somewhere in the app a link can lead.
    enum Destination: Equatable {
        case subject(Subject)
        case category(PhotoCategory)
        case game(Game)

        var url: URL {
            switch self {
            case .subject(let subject): DeepLink.url(host: "subject", name: subject.id)
            case .category(let category): DeepLink.url(host: "category", name: category.id)
            case .game(let game): DeepLink.url(host: "game", name: game.id)
            }
        }
    }

    static func url(for subject: Subject) -> URL { Destination.subject(subject).url }

    /// What a link points at, if it is one of ours and names something that exists.
    static func destination(from url: URL, in categories: [PhotoCategory] = PhotoCategory.all) -> Destination? {
        guard url.scheme == scheme, let host = url.host() else { return nil }
        let name = url.lastPathComponent
        switch host {
        case "subject": return categories.flatMap(\.subjects).first { $0.id == name }.map(Destination.subject)
        case "category": return categories.first { $0.id == name }.map(Destination.category)
        case "game": return Game.allCases.first { $0.id == name }.map(Destination.game)
        default: return nil
        }
    }

    /// The subject a link points at, if it is one of ours and names a known subject.
    static func subject(from url: URL, in categories: [PhotoCategory] = PhotoCategory.all) -> Subject? {
        guard case .subject(let subject) = destination(from: url, in: categories) else { return nil }
        return subject
    }

    private static func url(host: String, name: String) -> URL {
        var components = URLComponents()
        components.scheme = scheme
        components.host = host
        components.path = "/" + name
        return components.url!
    }
}

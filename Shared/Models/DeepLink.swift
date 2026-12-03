import Foundation

/// `seferkidsfun://subject/<name>` opens that subject's slideshow. Top Shelf items use it.
nonisolated enum DeepLink {
    static let scheme = "seferkidsfun"
    private static let subjectHost = "subject"

    static func url(for subject: Subject) -> URL {
        var components = URLComponents()
        components.scheme = scheme
        components.host = subjectHost
        components.path = "/" + subject.id
        return components.url!
    }

    /// The subject a link points at, if it is one of ours and names a known subject.
    static func subject(from url: URL, in categories: [PhotoCategory] = PhotoCategory.all) -> Subject? {
        guard url.scheme == scheme, url.host() == subjectHost else { return nil }
        let id = url.lastPathComponent
        return categories.flatMap(\.subjects).first { $0.id == id }
    }
}

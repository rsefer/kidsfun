import Foundation

/// What a slideshow plays: one subject, or a mix from a whole category.
enum SlideshowSource: Hashable, Identifiable {
    case subject(Subject)
    case category(PhotoCategory)

    var id: String {
        switch self {
        case .subject(let subject): "subject:\(subject.id)"
        case .category(let category): "category:\(category.id)"
        }
    }

    var title: String {
        switch self {
        case .subject(let subject): subject.name
        case .category(let category): category.title
        }
    }
}

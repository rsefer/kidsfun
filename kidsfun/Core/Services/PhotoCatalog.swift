import Foundation
import Observation

/// The categories on the home screen and their subjects' lead photos.
@Observable
final class PhotoCatalog {
    let categories: [PhotoCategory]
    private(set) var leadImages: [Subject.ID: URL] = [:]
    /// Curated picture URLs for subjects whose lead photo makes a poor game picture.
    private(set) var gameImages: [Subject.ID: URL] = [:]
    private(set) var isLoading = false
    private(set) var failureMessage: String?

    private let client: WikipediaClient

    init(categories: [PhotoCategory] = PhotoCategory.all, client: WikipediaClient = .shared) {
        self.categories = categories
        self.client = client
    }

    /// The categories (in order) with only the subjects matching `query`; categories with no match are dropped.
    func categories(matching query: String) -> [PhotoCategory] {
        categories.compactMap { $0.filtered(by: query) }
    }

    private var subjects: [Subject] { categories.flatMap(\.subjects) }

    /// Subjects that have a lead photo, which the games draw their pictures from.
    var gameSubjects: [Subject] {
        subjects.filter { leadImages[$0.id] != nil }
    }

    /// The picture a game shows for a subject: its curated game photo if it has one, otherwise its lead photo.
    func gameImage(for subject: Subject) -> URL? {
        gameImages[subject.id] ?? leadImages[subject.id]
    }

    /// One lead photo per category (its first subject that has one), in category order, for the Home screen.
    var categoryCoverImages: [URL] {
        categories.compactMap { category in
            category.subjects.lazy.compactMap { self.leadImages[$0.id] }.first
        }
    }

    /// Loads the lead photos unless they're already here (the Games tab uses this; Photos pulls to refresh).
    func loadIfNeeded() async {
        guard leadImages.isEmpty else { return }
        await load()
    }

    func load() async {
        guard !isLoading else { return }
        isLoading = true
        defer { isLoading = false }
        do {
            leadImages = try await client.leadImages(for: subjects)
            // Curated game photos are a nicety: if they fail to load, games fall back to the lead photos.
            gameImages = (try? await client.gameImages(for: subjects)) ?? [:]
            failureMessage = nil
            ImagePipeline.prefetch(Array(leadImages.values) + Array(gameImages.values))
        } catch {
            failureMessage = error.localizedDescription
        }
    }
}

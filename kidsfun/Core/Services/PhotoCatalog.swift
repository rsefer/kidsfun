import Foundation
import Observation

/// The categories on the home screen and their subjects' lead photos.
@Observable
final class PhotoCatalog {
    let categories: [PhotoCategory]
    private(set) var leadImages: [Subject.ID: URL] = [:]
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

    func load() async {
        guard !isLoading else { return }
        isLoading = true
        defer { isLoading = false }
        do {
            // Subjects with a curated lead file use it; the rest use their article's lead photo.
            let curated = subjects.filter { $0.leadFile != nil }
            async let urlsByArticle = client.leadImages(for: subjects.filter { $0.leadFile == nil }.map(\.leadArticle))
            async let urlsByFile = client.fileImages(for: curated.compactMap(\.leadFile))
            let (articleURLs, fileURLs) = try await (urlsByArticle, urlsByFile)
            leadImages = Dictionary(uniqueKeysWithValues: subjects.compactMap { subject in
                let url = subject.leadFile.map { fileURLs[$0] } ?? articleURLs[subject.leadArticle]
                return url.map { (subject.id, $0) }
            })
            failureMessage = nil
            ImagePipeline.prefetch(Array(leadImages.values))
        } catch {
            failureMessage = error.localizedDescription
        }
    }
}

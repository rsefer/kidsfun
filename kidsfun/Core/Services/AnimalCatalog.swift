import Foundation
import Observation

/// The animals on the home screen and their lead photos.
@Observable
final class AnimalCatalog {
    let animals: [Animal]
    private(set) var leadImages: [Animal.ID: URL] = [:]
    private(set) var isLoading = false
    private(set) var failureMessage: String?

    private let client: WikipediaClient

    init(animals: [Animal] = Animal.all, client: WikipediaClient = .shared) {
        self.animals = animals
        self.client = client
    }

    func load() async {
        guard !isLoading else { return }
        isLoading = true
        defer { isLoading = false }
        do {
            let urlsByArticle = try await client.leadImages(for: animals.map(\.leadArticle))
            leadImages = Dictionary(uniqueKeysWithValues: animals.compactMap { animal in
                urlsByArticle[animal.leadArticle].map { (animal.id, $0) }
            })
            failureMessage = nil
            ImagePipeline.prefetch(Array(leadImages.values))
        } catch {
            failureMessage = error.localizedDescription
        }
    }
}

import Foundation
import Observation

@Observable
final class SlideshowModel {
    enum Phase: Equatable {
        case loading
        case ready
        case failed(String)
    }

    static let slideCountRange = 10...20
    static let prefetchDistance = 3

    let subject: Subject
    private(set) var phase: Phase = .loading
    private(set) var photos: [SubjectPhoto] = []
    var index = 0
    var isPlaying = true

    private let client: WikipediaClient

    init(subject: Subject, client: WikipediaClient = .shared) {
        self.subject = subject
        self.client = client
    }

    var currentPhoto: SubjectPhoto? {
        photos.indices.contains(index) ? photos[index] : nil
    }

    func load() async {
        guard photos.isEmpty else { return }
        phase = .loading
        do {
            let pool = try await client.photoPool(for: subject)
            var generator = SystemRandomNumberGenerator()
            photos = Self.selectSlides(from: pool, using: &generator)
            index = 0
            phase = .ready
            prefetchUpcoming()
        } catch {
            phase = .failed(error.localizedDescription)
        }
    }

    /// A random 10–20 photos from the pool (or all of it, if the pool is smaller).
    static func selectSlides(from pool: [SubjectPhoto], using generator: inout some RandomNumberGenerator) -> [SubjectPhoto] {
        let count = Int.random(in: slideCountRange, using: &generator)
        return Array(pool.shuffled(using: &generator).prefix(count))
    }

    func next() { move(by: 1) }
    func previous() { move(by: -1) }

    private func move(by offset: Int) {
        guard !photos.isEmpty else { return }
        index = (index + offset + photos.count) % photos.count
        prefetchUpcoming()
    }

    private func prefetchUpcoming() {
        let urls = (0...Self.prefetchDistance).compactMap { offset -> URL? in
            guard !photos.isEmpty else { return nil }
            return photos[(index + offset) % photos.count].imageURL
        }
        ImagePipeline.prefetch(urls)
    }
}

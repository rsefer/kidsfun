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
    /// A category slideshow draws from this many randomly chosen subjects, keeping the number of requests modest.
    static let categorySubjectCount = 6

    let source: SlideshowSource
    private(set) var phase: Phase = .loading
    private(set) var photos: [SubjectPhoto] = []
    var index = 0
    var isPlaying = true

    private let client: WikipediaClient

    init(source: SlideshowSource, client: WikipediaClient = .shared) {
        self.source = source
        self.client = client
    }

    convenience init(subject: Subject, client: WikipediaClient = .shared) {
        self.init(source: .subject(subject), client: client)
    }

    var currentPhoto: SubjectPhoto? {
        photos.indices.contains(index) ? photos[index] : nil
    }

    func load() async {
        guard photos.isEmpty else { return }
        phase = .loading
        do {
            var generator = SystemRandomNumberGenerator()
            switch source {
            case .subject(let subject):
                let pool = try await client.photoPool(for: subject)
                let slides = Self.selectSlides(from: pool, using: &generator)
                photos = Self.assigningFunFacts(subject.funFacts, to: slides, using: &generator)
            case .category(let category):
                let subjects = Array(category.subjects.shuffled(using: &generator).prefix(Self.categorySubjectCount))
                photos = Self.categorySlides(from: try await loadPools(for: subjects), using: &generator)
            }
            index = 0
            phase = .ready
            prefetchUpcoming()
        } catch {
            phase = .failed(error.localizedDescription)
        }
    }

    /// Photo pools for several subjects at once. A subject that fails to load is skipped; all failing is an error.
    private func loadPools(for subjects: [Subject]) async throws -> [(subject: Subject, photos: [SubjectPhoto])] {
        let client = client
        let outcomes = await withTaskGroup(of: (Subject, Result<[SubjectPhoto], any Error>).self) { group in
            for subject in subjects {
                group.addTask {
                    do { return (subject, .success(try await client.photoPool(for: subject))) } catch { return (subject, .failure(error)) }
                }
            }
            var collected: [(Subject, Result<[SubjectPhoto], any Error>)] = []
            for await outcome in group { collected.append(outcome) }
            return collected
        }
        let pools = outcomes.compactMap { subject, result in (try? result.get()).map { (subject: subject, photos: $0) } }
        if pools.isEmpty, let error = outcomes.compactMap({ outcome -> (any Error)? in if case .failure(let error) = outcome.1 { error } else { nil } }).first {
            throw error
        }
        guard !pools.isEmpty else { throw WikipediaError.noPhotos }
        return pools.sorted { $0.subject.name < $1.subject.name }
    }

    /// A random 10–20 photos drawn evenly from several subjects' pools, shuffled together, with each pictured
    /// subject's fun facts spread over its slides.
    static func categorySlides(
        from pools: [(subject: Subject, photos: [SubjectPhoto])],
        using generator: inout some RandomNumberGenerator
    ) -> [SubjectPhoto] {
        let count = Int.random(in: slideCountRange, using: &generator)
        var queues = pools.map { (subject: $0.subject, photos: $0.photos.shuffled(using: &generator)[...]) }
        var picked: [(subject: Subject, photo: SubjectPhoto)] = []
        while picked.count < count, queues.contains(where: { !$0.photos.isEmpty }) {
            for offset in queues.indices where picked.count < count {
                if let photo = queues[offset].photos.popFirst() {
                    picked.append((queues[offset].subject, photo))
                }
            }
        }
        picked.shuffle(using: &generator)
        // Each subject's facts go on distinct slides of that subject, so a fact always matches its photo.
        for subject in Set(picked.map(\.subject)) {
            let slides = picked.indices.filter { picked[$0].subject == subject }
            for (fact, slide) in zip(subject.funFacts.shuffled(using: &generator), slides.shuffled(using: &generator)) {
                picked[slide].photo.funFact = fact
            }
        }
        return picked.map(\.photo)
    }

    /// A random 10–20 photos from the pool (or all of it, if the pool is smaller).
    static func selectSlides(from pool: [SubjectPhoto], using generator: inout some RandomNumberGenerator) -> [SubjectPhoto] {
        let count = Int.random(in: slideCountRange, using: &generator)
        return Array(pool.shuffled(using: &generator).prefix(count))
    }

    /// Spreads the subject's fun facts over randomly chosen slides, each fact at most once, as the main caption in
    /// place of the photo's. With more slides than facts the rest keep their captions; with more facts than slides
    /// the extras go unused. Subjects without facts change nothing.
    static func assigningFunFacts(_ facts: [String], to photos: [SubjectPhoto], using generator: inout some RandomNumberGenerator) -> [SubjectPhoto] {
        var photos = photos
        for (fact, slide) in zip(facts.shuffled(using: &generator), photos.indices.shuffled(using: &generator)) {
            photos[slide].funFact = fact
        }
        return photos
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

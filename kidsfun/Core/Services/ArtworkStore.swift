import Foundation
import Observation

/// The child's pictures, newest first, saved in `UserDefaults` (the one place every platform, Apple TV included, lets
/// an app keep data). Every change is saved straight away.
@MainActor
@Observable
final class ArtworkStore {
    private(set) var artworks: [Artwork]

    @ObservationIgnored private let defaults: UserDefaults
    private static let key = "artworks"

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        let stored = defaults.data(forKey: Self.key).flatMap { try? JSONDecoder().decode([Artwork].self, from: $0) } ?? []
        artworks = stored.sorted { $0.modifiedAt > $1.modifiedAt }
    }

    func artwork(withID id: Artwork.ID) -> Artwork? {
        artworks.first { $0.id == id }
    }

    /// Starts a new, empty picture and returns its id.
    @discardableResult
    func create(background: ArtworkBackground) -> Artwork.ID {
        let artwork = Artwork(background: background)
        artworks.insert(artwork, at: 0)
        save()
        return artwork.id
    }

    /// Changes a picture. Pictures that were changed rise to the front of the list.
    func edit(_ id: Artwork.ID, _ change: (inout Artwork) -> Void) {
        guard let index = artworks.firstIndex(where: { $0.id == id }) else { return }
        var artwork = artworks.remove(at: index)
        change(&artwork)
        artworks.insert(artwork, at: 0)
        save()
    }

    func delete(_ id: Artwork.ID) {
        artworks.removeAll { $0.id == id }
        save()
    }

    private func save() {
        defaults.set(try? JSONEncoder().encode(artworks), forKey: Self.key)
    }
}

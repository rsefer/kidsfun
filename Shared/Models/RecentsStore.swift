import Foundation

/// The slideshows and games opened most recently, newest first. The app writes it and the Apple TV Top Shelf reads it, so
/// it lives in the App Group's defaults (falling back to the app's own when the group isn't available, as in tests).
nonisolated struct RecentsStore: @unchecked Sendable {
    static let limit = 8
    private let defaults: UserDefaults
    private let key = "recentLinks"

    init(defaults: UserDefaults = RecentsStore.sharedDefaults) {
        self.defaults = defaults
    }

    /// The App Group's defaults; the group's name is in each target's Info.plist.
    static var sharedDefaults: UserDefaults {
        let group = Bundle.main.object(forInfoDictionaryKey: "AppGroupIdentifier") as? String
        return group.flatMap { UserDefaults(suiteName: $0) } ?? .standard
    }

    var destinations: [DeepLink.Destination] {
        (defaults.stringArray(forKey: key) ?? []).compactMap { URL(string: $0) }.compactMap { DeepLink.destination(from: $0) }
    }

    /// Puts a destination at the front, dropping any earlier copy and the oldest beyond the limit.
    func record(_ destination: DeepLink.Destination) {
        let link = destination.url.absoluteString
        let links = [link] + (defaults.stringArray(forKey: key) ?? []).filter { $0 != link }
        defaults.set(Array(links.prefix(Self.limit)), forKey: key)
    }
}

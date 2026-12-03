import Foundation
import Observation

/// Parent-controlled preferences, persisted in `UserDefaults`.
@Observable
final class AppSettings {
    static let slideSecondsChoices = [4, 6, 8, 12, 20]

    /// How long each slide stays up while a slideshow plays.
    var slideSeconds: Int {
        didSet { defaults.set(slideSeconds, forKey: Key.slideSeconds) }
    }
    var showsCaptions: Bool {
        didSet { defaults.set(showsCaptions, forKey: Key.showsCaptions) }
    }
    /// Titles of categories hidden from the Photos screen.
    var hiddenCategories: Set<String> {
        didSet { defaults.set(hiddenCategories.sorted(), forKey: Key.hiddenCategories) }
    }

    /// Whether leaving a game asks a grown-up question first.
    var requiresParentGate: Bool {
        didSet { defaults.set(requiresParentGate, forKey: Key.requiresParentGate) }
    }
    /// Whether games speak their prompts aloud.
    var speaksAloud: Bool {
        didSet { defaults.set(speaksAloud, forKey: Key.speaksAloud) }
    }

    private let defaults: UserDefaults

    private enum Key {
        static let slideSeconds = "slideSeconds"
        static let showsCaptions = "showsCaptions"
        static let hiddenCategories = "hiddenCategories"
        static let requiresParentGate = "requiresParentGate"
        static let speaksAloud = "speaksAloud"
    }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        let stored = defaults.integer(forKey: Key.slideSeconds)
        slideSeconds = Self.slideSecondsChoices.contains(stored) ? stored : Int(PlatformMetrics.slideshowInterval.components.seconds)
        showsCaptions = defaults.object(forKey: Key.showsCaptions) as? Bool ?? true
        hiddenCategories = Set(defaults.stringArray(forKey: Key.hiddenCategories) ?? [])
        requiresParentGate = defaults.object(forKey: Key.requiresParentGate) as? Bool ?? true
        speaksAloud = defaults.object(forKey: Key.speaksAloud) as? Bool ?? true
    }

    var slideInterval: Duration { .seconds(slideSeconds) }

    func isVisible(_ category: PhotoCategory) -> Bool {
        !hiddenCategories.contains(category.title)
    }

    /// Whether a category is shown. At least one always stays on, so the Photos screen is never empty.
    func setVisible(_ category: PhotoCategory, _ isVisible: Bool, among categories: [PhotoCategory]) {
        if isVisible {
            hiddenCategories.remove(category.title)
        } else if categories.filter(self.isVisible).count > 1 {
            hiddenCategories.insert(category.title)
        }
    }
}

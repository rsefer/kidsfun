import Foundation
import Testing
@testable import KidsFun

struct AppSettingsTests {
    private func makeDefaults() -> UserDefaults {
        let name = "AppSettingsTests-\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: name)!
        defaults.removePersistentDomain(forName: name)
        return defaults
    }

    @Test func startsWithPlatformDefaults() {
        let settings = AppSettings(defaults: makeDefaults())
        #expect(settings.slideInterval == PlatformMetrics.slideshowInterval)
        #expect(settings.showsCaptions)
        #expect(settings.hiddenCategories.isEmpty)
    }

    @Test func persistsChanges() {
        let defaults = makeDefaults()
        let settings = AppSettings(defaults: defaults)
        settings.slideSeconds = 12
        settings.showsCaptions = false
        settings.setVisible(.dinosaurs, false, among: PhotoCategory.all)

        let reloaded = AppSettings(defaults: defaults)
        #expect(reloaded.slideSeconds == 12)
        #expect(!reloaded.showsCaptions)
        #expect(!reloaded.isVisible(.dinosaurs))
        #expect(reloaded.isVisible(.animals))
    }

    @Test func atLeastOneCategoryStaysVisible() {
        let settings = AppSettings(defaults: makeDefaults())
        settings.setVisible(.animals, false, among: PhotoCategory.all)
        settings.setVisible(.dinosaurs, false, among: PhotoCategory.all)
        #expect(settings.isVisible(.dinosaurs))
        #expect(!settings.isVisible(.animals))
    }

    @Test func ignoresUnsupportedStoredDurations() {
        let defaults = makeDefaults()
        defaults.set(999, forKey: "slideSeconds")
        #expect(AppSettings(defaults: defaults).slideInterval == PlatformMetrics.slideshowInterval)
    }
}

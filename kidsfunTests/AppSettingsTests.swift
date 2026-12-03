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
        #expect(settings.requiresParentGate, "the parent gate is on unless a grown-up turns it off")
        #expect(settings.speaksAloud)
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

    @Test func persistsGameSettings() {
        let defaults = makeDefaults()
        let settings = AppSettings(defaults: defaults)
        settings.requiresParentGate = false
        settings.speaksAloud = false

        let reloaded = AppSettings(defaults: defaults)
        #expect(!reloaded.requiresParentGate)
        #expect(!reloaded.speaksAloud)
    }

    @Test func atLeastOneCategoryStaysVisible() {
        let settings = AppSettings(defaults: makeDefaults())
        for category in PhotoCategory.all {
            settings.setVisible(category, false, among: PhotoCategory.all)
        }
        #expect(PhotoCategory.all.filter(settings.isVisible).map(\.title) == [PhotoCategory.all.last!.title])
    }

    @Test func ignoresUnsupportedStoredDurations() {
        let defaults = makeDefaults()
        defaults.set(999, forKey: "slideSeconds")
        #expect(AppSettings(defaults: defaults).slideInterval == PlatformMetrics.slideshowInterval)
    }
}

import Foundation
import Testing
@testable import KidsFun

struct ArtworkTests {
    private let lion = Sticker(emoji: "🦁", name: "Lion")

    @Test func stickersCanBeAddedWithoutLimitUpToTheCeiling() {
        var artwork = Artwork(background: .blank)
        for _ in 0..<40 { artwork.add(lion) }
        #expect(artwork.placements.count == 40)
        for _ in 0..<(Artwork.maximumStickers + 10) { artwork.add(lion) }
        #expect(artwork.placements.count == Artwork.maximumStickers)
        #expect(artwork.add(lion) == nil)
    }

    @Test func placementsStayOnThePicture() {
        var artwork = Artwork(background: .sky)
        let id = artwork.add(lion, x: 1, y: 0, jitter: 0)
        #expect(artwork.placements[0].x <= 0.96 && artwork.placements[0].y >= 0.04)
        artwork.move(id!, toX: 3, y: -2)
        #expect(artwork.placements[0].x == 1 && artwork.placements[0].y == 0)
    }

    @Test func scalingAndRotatingStayInRange() {
        var artwork = Artwork(background: .blank)
        let id = artwork.add(lion)!
        for _ in 0..<30 { artwork.scale(id, by: 1.5) }
        #expect(artwork.placements[0].scale == StickerPlacement.scaleRange.upperBound)
        for _ in 0..<30 { artwork.scale(id, by: 0.5) }
        #expect(artwork.placements[0].scale == StickerPlacement.scaleRange.lowerBound)
        artwork.rotate(id, by: -30)
        #expect(artwork.placements[0].rotation == 330)
        artwork.rotate(id, by: 60)
        #expect(artwork.placements[0].rotation == 30)
    }

    @Test func bringToFrontAndRemove() {
        var artwork = Artwork(background: .blank)
        let first = artwork.add(lion)!
        let second = artwork.add(Sticker(emoji: "🐘", name: "Elephant"))!
        artwork.bringToFront(first)
        #expect(artwork.placements.map(\.id) == [second, first])
        artwork.remove(second)
        #expect(artwork.placements.map(\.id) == [first])
        artwork.removeAll()
        #expect(artwork.placements.isEmpty)
    }

    @Test func artworkSurvivesEncoding() throws {
        var artwork = Artwork(background: .ocean)
        artwork.add(lion)
        let decoded = try JSONDecoder().decode(Artwork.self, from: JSONEncoder().encode(artwork))
        #expect(decoded == artwork)
    }

    @Test func catalogHasCategoriesWithUniqueNamedStickers() {
        #expect(StickerCatalog.categories.count >= 5)
        let stickers = StickerCatalog.categories.flatMap(\.stickers)
        #expect(stickers.allSatisfy { !$0.name.isEmpty && !$0.emoji.isEmpty })
        for category in StickerCatalog.categories {
            #expect(Set(category.stickers.map(\.id)).count == category.stickers.count)
            #expect(category.stickers.count >= 5)
        }
        #expect(StickerCatalog.sticker(withID: "🦁")?.name == "Lion")
        #expect(ArtworkBackground.allCases.count >= 4)
        #expect(ArtworkBackground.allCases.first == .blank)
    }

    @MainActor
    @Test func storeSavesEditsAndPutsTheNewestFirst() throws {
        let suite = "ArtworkStoreTests-\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }

        let store = ArtworkStore(defaults: defaults)
        let first = store.create(background: .sky)
        let second = store.create(background: .space)
        #expect(store.artworks.map(\.id) == [second, first])
        store.edit(first) { $0.add(lion) }
        #expect(store.artworks.map(\.id) == [first, second])

        let reloaded = ArtworkStore(defaults: defaults)
        #expect(reloaded.artworks.map(\.id) == [first, second])
        #expect(reloaded.artwork(withID: first)?.placements.count == 1)
        reloaded.delete(first)
        #expect(ArtworkStore(defaults: defaults).artworks.map(\.id) == [second])
    }
}

struct ArtworkEditorLayoutTests {
    private let sizes: [CGSize] = [
        CGSize(width: 360, height: 700), CGSize(width: 820, height: 1000), CGSize(width: 1180, height: 780),
        CGSize(width: 700, height: 640), CGSize(width: 1800, height: 800), CGSize(width: 1400, height: 800),
    ]

    @Test func pictureAndTrayFitAndKeepThePictureShape() {
        for size in sizes {
            let layout = ArtworkEditorLayout.best(in: size, spacing: 16, minTrayWidth: 250, minTrayHeight: 130)
            #expect(abs(layout.canvas.width / layout.canvas.height - ArtworkLayout.aspectRatio) < 0.001)
            if layout.isBeside {
                #expect(layout.canvas.width + 16 + layout.trayLength <= size.width + 0.5)
                #expect(layout.canvas.height <= size.height + 0.5)
                #expect(layout.trayLength >= 250 - 0.5)
            } else {
                #expect(layout.canvas.height + 16 + layout.trayLength <= size.height + 0.5)
                #expect(layout.canvas.width <= size.width + 0.5)
                #expect(layout.trayLength >= 130 - 0.5)
            }
        }
    }

    @Test func tallScreensPutTheTrayBelowAndWideOnesBeside() {
        #expect(!ArtworkEditorLayout.best(in: CGSize(width: 360, height: 700), spacing: 16, minTrayWidth: 250, minTrayHeight: 130).isBeside)
        #expect(ArtworkEditorLayout.best(in: CGSize(width: 1400, height: 800), spacing: 16, minTrayWidth: 250, minTrayHeight: 130).isBeside)
    }
}

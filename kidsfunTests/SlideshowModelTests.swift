import Foundation
import Testing
@testable import KidsFun

struct SlideshowModelTests {
    @Test func selectsBetweenTenAndTwentyUniqueSlides() {
        let pool = (1...60).map(Fixtures.photo)
        var generator = SeededGenerator(seed: 7)
        for _ in 0..<50 {
            let slides = SlideshowModel.selectSlides(from: pool, using: &generator)
            #expect(SlideshowModel.slideCountRange.contains(slides.count))
            #expect(Set(slides.map(\.id)).count == slides.count)
        }
    }

    @Test func usesTheWholePoolWhenItIsSmall() {
        let pool = (1...6).map(Fixtures.photo)
        var generator = SeededGenerator(seed: 1)
        #expect(SlideshowModel.selectSlides(from: pool, using: &generator).count == 6)
    }

    @Test func differentSeedsGiveDifferentSlideshows() {
        let pool = (1...60).map(Fixtures.photo)
        var first = SeededGenerator(seed: 1), second = SeededGenerator(seed: 2)
        #expect(SlideshowModel.selectSlides(from: pool, using: &first).map(\.id)
            != SlideshowModel.selectSlides(from: pool, using: &second).map(\.id))
    }

    @Test func loadsSlidesAndWrapsAround() async {
        let pool = (1...30).map { index in
            """
            {"title": "File:Photo \(index).jpg", "imageinfo": [{"width": 1600, "height": 1000, "mime": "image/jpeg",
              "thumburl": "https://thumb.example/\(index).jpg"}]}
            """
        }.joined(separator: ",")
        let titles = (1...30).map { #"{"title": "File:Photo \#($0).jpg"}"# }.joined(separator: ",")
        let client = WikipediaClient(transport: StubTransport { request in
            let body = request.queryValue("prop") == "images"
                ? #"{"query": {"pages": [{"title": "Lion", "images": [\#(titles)]}]}}"#
                : #"{"query": {"pages": [\#(pool)]}}"#
            return Data(body.utf8)
        })
        let model = SlideshowModel(subject: Subject(name: "Lion", articles: ["Lion"]), client: client)
        await model.load()

        #expect(model.phase == .ready)
        #expect(SlideshowModel.slideCountRange.contains(model.photos.count))
        #expect(model.index == 0)
        model.previous()
        #expect(model.index == model.photos.count - 1)
        model.next()
        #expect(model.index == 0)
    }

    @Test func reportsFailure() async {
        let client = WikipediaClient(transport: StubTransport { _ in throw WikipediaError.badStatus(503) })
        let model = SlideshowModel(subject: Subject(name: "Lion", articles: ["Lion"]), client: client)
        await model.load()
        #expect(model.phase == .failed(WikipediaError.badStatus(503).localizedDescription))
    }
}

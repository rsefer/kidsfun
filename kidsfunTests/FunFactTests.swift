import Foundation
import Testing
@testable import KidsFun

struct FunFactTests {
    private func photo(_ id: String) -> SubjectPhoto {
        SubjectPhoto(id: id, imageURL: URL(string: "https://example.com/\(id).jpg")!, caption: "Caption \(id)", credit: nil, width: 1600, height: 1000)
    }

    @Test func everyFactIsUsedOnceWhenThereAreEnoughSlides() {
        let photos = (0..<7).map { photo("p\($0)") }
        let facts = ["A", "B", "C"]
        for seed in UInt64(1)...20 {
            var generator = SeededGenerator(seed: seed)
            let result = SlideshowModel.assigningFunFacts(facts, to: photos, using: &generator)
            let used = result.compactMap(\.funFact)
            #expect(used.sorted() == facts, "all facts shown, none twice")
            #expect(result.filter { $0.funFact == nil }.allSatisfy { $0.headline == $0.caption })
        }
    }

    @Test func extraFactsAreDroppedWhenSlidesRunOut() {
        var generator = SeededGenerator(seed: 5)
        let result = SlideshowModel.assigningFunFacts(["A", "B", "C", "D", "E"], to: (0..<2).map { photo("p\($0)") }, using: &generator)
        let used = result.compactMap(\.funFact)
        #expect(used.count == 2)
        #expect(Set(used).count == 2, "no repeats even when facts outnumber slides")
    }

    @Test func factsLandOnDifferentSlidesAcrossSlideshows() {
        let photos = (0..<10).map { photo("p\($0)") }
        let slides = Set((UInt64(1)...30).map { seed -> Int? in
            var generator = SeededGenerator(seed: seed)
            return SlideshowModel.assigningFunFacts(["A"], to: photos, using: &generator).firstIndex { $0.funFact != nil }
        })
        #expect(slides.count > 3)
    }

    @Test func subjectsWithoutFactsKeepPhotoCaptions() {
        var generator = SeededGenerator(seed: 1)
        let result = SlideshowModel.assigningFunFacts([], to: [photo("a")], using: &generator)
        #expect(result.first?.funFact == nil)
        #expect(result.first?.headline == "Caption a")
    }

    @Test func aFunFactReplacesThePhotoCaption() {
        var slide = photo("a")
        slide.funFact = "Lions sleep a lot."
        #expect(slide.headline == "Lions sleep a lot.")
        #expect(slide.caption == "Caption a")
    }

    @Test func everyBuiltInSubjectHasFunFacts() {
        for subject in PhotoCategory.all.flatMap(\.subjects) {
            #expect(subject.funFacts.count >= 3, "\(subject.name) needs fun facts")
        }
    }
}

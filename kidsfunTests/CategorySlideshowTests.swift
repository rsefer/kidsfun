import Foundation
import Testing
@testable import KidsFun

struct CategorySlideshowTests {
    private func photos(_ prefix: String, count: Int) -> [SubjectPhoto] {
        (0..<count).map { index in
            SubjectPhoto(
                id: "\(prefix)\(index)", imageURL: URL(string: "https://example.com/\(prefix)\(index).jpg")!,
                caption: "Caption", credit: nil, width: 1600, height: 1000
            )
        }
    }

    private func pools() -> [(subject: Subject, photos: [SubjectPhoto])] {
        [
            (Subject(name: "Lion", articles: ["Lion"], funFacts: ["Lion fact"]), photos("lion", count: 30)),
            (Subject(name: "Tiger", articles: ["Tiger"], funFacts: ["Tiger fact"]), photos("tiger", count: 30)),
            (Subject(name: "Zebra", articles: ["Zebra"], funFacts: ["Zebra fact"]), photos("zebra", count: 30)),
        ]
    }

    @Test func mixesEverySubjectAndKeepsTheSlideCountInRange() {
        for seed in UInt64(1)...15 {
            var generator = SeededGenerator(seed: seed)
            let slides = SlideshowModel.categorySlides(from: pools(), using: &generator)
            #expect(SlideshowModel.slideCountRange.contains(slides.count))
            #expect(Set(slides.map { $0.id.prefix { $0.isLetter } }) == ["lion", "tiger", "zebra"])
            #expect(Set(slides.map(\.id)).count == slides.count, "no photo repeats")
        }
    }

    @Test func eachSubjectShowsAllItsFactsOnceOnItsOwnSlides() {
        // Lion, Tiger and Zebra each have a single fact here, and always contribute slides.
        for seed in UInt64(1)...15 {
            var generator = SeededGenerator(seed: seed)
            let slides = SlideshowModel.categorySlides(from: pools(), using: &generator)
            let facts = slides.compactMap(\.funFact)
            #expect(facts.sorted() == ["Lion fact", "Tiger fact", "Zebra fact"])
            for slide in slides {
                guard let fact = slide.funFact else { continue }
                #expect(fact == "\(slide.id.prefix { $0.isLetter }.capitalized) fact", "a fact sits on its own subject's photo")
            }
        }
    }

    @Test func aSubjectsSeveralFactsGoOnDifferentSlides() {
        var generator = SeededGenerator(seed: 11)
        let lion = Subject(name: "Lion", articles: ["Lion"], funFacts: ["One", "Two", "Three"])
        let slides = SlideshowModel.categorySlides(from: [(lion, photos("lion", count: 30))], using: &generator)
        #expect(slides.compactMap(\.funFact).sorted() == ["One", "Three", "Two"])
    }

    @Test func smallPoolsAreUsedUpWithoutRepeats() {
        var generator = SeededGenerator(seed: 3)
        let small = [(subject: Subject(name: "Lion", articles: ["Lion"]), photos: photos("lion", count: 4))]
        let slides = SlideshowModel.categorySlides(from: small, using: &generator)
        #expect(slides.count == 4)
        #expect(slides.allSatisfy { $0.funFact == nil }, "subjects without facts keep photo captions")
    }

    @Test func sourcesHaveStableIDsAndTitles() {
        #expect(SlideshowSource.category(.animals).title == "Animals")
        #expect(SlideshowSource.subject(PhotoCategory.animals.subjects[0]).id == "subject:\(PhotoCategory.animals.subjects[0].id)")
        #expect(SlideshowSource.category(.animals).id == "category:Animals")
    }
}

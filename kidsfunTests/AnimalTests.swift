import Testing
@testable import KidsFun

struct AnimalTests {
    @Test func startsWithTheRequestedAnimals() {
        let names = Animal.all.map(\.name)
        for expected in ["Gorilla", "Lion", "Tiger", "Hippo", "Rhino"] {
            #expect(names.contains(expected))
        }
    }

    @Test func everyAnimalHasAnArticleAndAUniqueID() {
        #expect(Animal.all.allSatisfy { !$0.articles.isEmpty })
        #expect(Set(Animal.all.map(\.id)).count == Animal.all.count)
    }

    @Test func keywordsDefaultToTheAnimalName() {
        #expect(Animal(name: "Hippo", articles: ["Hippopotamus"]).keywords == ["hippo"])
        #expect(Animal.all.allSatisfy { !$0.keywords.isEmpty })
    }

    @Test func photosIsTheDefaultMode() {
        #expect(FunMode.default == .photos)
    }
}

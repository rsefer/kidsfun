import Foundation
import Testing
@testable import KidsFun

struct SubjectTests {
    private var allSubjects: [Subject] { PhotoCategory.all.flatMap(\.subjects) }

    @Test func categoriesAreInDisplayOrder() {
        #expect(PhotoCategory.all.map(\.title) == ["Animals", "Ocean Animals", "Farm Animals", "Dinosaurs", "Space", "Vehicles"])
        #expect(PhotoCategory.all.allSatisfy { !$0.subjects.isEmpty })
    }

    @Test func animalsStartWithTheRequestedAnimals() {
        let names = PhotoCategory.animals.subjects.map(\.name)
        for expected in ["Gorilla", "Lion", "Tiger", "Hippo", "Rhino"] {
            #expect(names.contains(expected))
        }
    }

    @Test func dinosaursIncludeTheFamousOnes() {
        let names = PhotoCategory.dinosaurs.subjects.map(\.name)
        for expected in ["T. rex", "Triceratops", "Stegosaurus", "Velociraptor"] {
            #expect(names.contains(expected))
        }
    }

    @Test func everySubjectHasAnArticleAndAUniqueID() {
        #expect(allSubjects.allSatisfy { !$0.articles.isEmpty })
        #expect(Set(allSubjects.map(\.id)).count == allSubjects.count)
        #expect(Set(allSubjects.map(\.leadArticle)).count == allSubjects.count)
    }

    @Test func animalsArePhotographedAndDinosaursArePaleoart() {
        #expect(PhotoCategory.animals.subjects.allSatisfy { $0.style == .photographs })
        #expect(PhotoCategory.dinosaurs.subjects.allSatisfy { $0.style == .paleoart })
        #expect(PhotoCategory.dinosaurs.subjects.allSatisfy { $0.commonsCategories.count == 2 && $0.leadFile?.hasPrefix("File:") == true })
    }

    @Test func keywordsDefaultToTheSubjectName() {
        #expect(Subject(name: "Hippo", articles: ["Hippopotamus"]).keywords == ["hippo"])
        #expect(allSubjects.allSatisfy { !$0.keywords.isEmpty })
    }

    @Test func dinosaursComeFromRestorationAndModelCategories() {
        let trex = PhotoCategory.dinosaurs.subjects.first { $0.name == "T. rex" }
        #expect(trex?.leadArticle == "Tyrannosaurus")
        #expect(trex?.commonsCategories == ["Tyrannosaurus life restorations", "Tyrannosaurus models"])
        #expect(trex?.leadFile == "File:Trexg.jpg")
    }

    @Test func subjectsAreAlphabeticalWithinEachCategory() {
        for category in PhotoCategory.all {
            let names = category.subjects.map(\.name)
            #expect(names == names.sorted { $0.localizedStandardCompare($1) == .orderedAscending }, "\(category.title)")
        }
        #expect(PhotoCategory.animals.subjects.first?.name == "Cheetah")
        #expect(PhotoCategory.dinosaurs.subjects.first?.name == "Allosaurus")
        #expect(PhotoCategory(title: "Test", subjects: [Subject(name: "b", articles: ["b"]), Subject(name: "A", articles: ["a"])])
            .subjects.map(\.name) == ["A", "b"], "sorting ignores case")
    }

    @Test func searchMatchesNamesArticlesAndCategoryTitles() {
        let all = PhotoCategory.all
        func names(_ query: String) -> [String] {
            all.compactMap { $0.filtered(by: query) }.flatMap(\.subjects).map(\.name)
        }
        #expect(names("lion") == ["Lion"])
        #expect(names("LION") == ["Lion"], "case-insensitive")
        #expect(names("hippopotamus") == ["Hippo"], "matches the article title")
        #expect(names("tyrannosaurus") == ["T. rex"])
        #expect(names("rex") == ["T. rex"])
        #expect(names("saurus").contains("Stegosaurus"))
        #expect(names("dino").count == PhotoCategory.dinosaurs.subjects.count, "category title keeps every subject")
        #expect(names("  ").count == allSubjects.count, "blank query keeps everything")
        #expect(names("zzzz").isEmpty)
    }

    @Test func searchDropsCategoriesWithoutMatchesAndKeepsOrder() {
        let catalog = PhotoCatalog()
        #expect(catalog.categories(matching: "").map(\.title) == PhotoCategory.all.map(\.title))
        #expect(catalog.categories(matching: "lion").map(\.title) == ["Animals"])
        #expect(catalog.categories(matching: "triceratops").map(\.title) == ["Dinosaurs"])
        #expect(catalog.categories(matching: "e").flatMap(\.subjects).map(\.name).first == "Cheetah")
        #expect(catalog.categories(matching: "zzzz").isEmpty)
    }

    @Test func photosIsTheDefaultMode() {
        #expect(FunMode.default == .photos)
    }

    @Test func homeOffersPhotosGamesAndArtwork() {
        #expect(FunMode.allCases == [.photos, .games, .artwork])
    }

    @Test func dinosaursUseRealPhotosInGames() throws {
        let dinosaurs = try #require(PhotoCategory.all.first { $0.title == "Dinosaurs" })
        #expect(dinosaurs.subjects.allSatisfy { $0.gameFile != nil && $0.gameFile != $0.leadFile })
    }

    @Test func planetsAreLeftOutOfPuzzles() {
        let flat = PhotoCategory.all.flatMap(\.subjects).filter(\.plainBackdrop).map(\.name)
        #expect(flat.contains("Mars"))
        #expect(!flat.contains("Lion"))
    }
}

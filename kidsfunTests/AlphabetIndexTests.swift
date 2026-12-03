import Testing
@testable import KidsFun

struct AlphabetIndexTests {
    private func subject(_ name: String) -> Subject { Subject(name: name, articles: [name]) }

    @Test func groupsAcrossCategoriesByFirstLetter() {
        let index = AlphabetIndex(subjects: ["Airplane", "Ape", "Cow", "Cheetah", "Zebra"].map(subject))
        #expect(index.letters == ["A", "C", "Z"])
        #expect(index.subjects(for: "C").map(\.name).sorted() == ["Cheetah", "Cow"])
        #expect(index.subjects(for: "B").isEmpty)
    }

    @Test func dottedNamesUseTheirFirstLetter() {
        #expect(AlphabetIndex.letter(of: subject("T. rex")) == "T")
    }

    @Test func everyLetterHasASpokenName() {
        for scalar in "ABCDEFGHIJKLMNOPQRSTUVWXYZ" {
            #expect(AlphabetIndex.spokenName(of: scalar).count >= 2)
        }
    }

    @Test func catalogCoversTheWholeAlphabet() {
        let all = PhotoCategory.all.flatMap(\.subjects)
        #expect(String(AlphabetIndex(subjects: all).letters) == "ABCDEFGHIJKLMNOPQRSTUVWXYZ")
    }
}

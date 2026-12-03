import Foundation
import Testing
@testable import KidsFun

struct DeepLinkTests {
    @Test(arguments: PhotoCategory.all.flatMap(\.subjects))
    func everySubjectRoundTripsThroughItsLink(subject: Subject) {
        #expect(DeepLink.subject(from: DeepLink.url(for: subject)) == subject)
    }

    @Test func spacesAreEncoded() {
        let polarBear = Subject(name: "Polar Bear", articles: ["Polar bear"])
        #expect(DeepLink.url(for: polarBear).absoluteString == "seferkidsfun://subject/Polar%20Bear")
    }

    @Test func ignoresForeignOrUnknownLinks() {
        #expect(DeepLink.subject(from: URL(string: "https://example.com/subject/Lion")!) == nil)
        #expect(DeepLink.subject(from: URL(string: "seferkidsfun://subject/Unicorn")!) == nil)
        #expect(DeepLink.subject(from: URL(string: "seferkidsfun://other/Lion")!) == nil)
    }

    @Test func everyCategoryAndGameSurvivesARoundTrip() {
        for category in PhotoCategory.all {
            #expect(DeepLink.destination(from: DeepLink.Destination.category(category).url) == .category(category))
        }
        for game in Game.allCases {
            #expect(DeepLink.destination(from: DeepLink.Destination.game(game).url) == .game(game))
        }
    }

    @Test func unknownGamesAndCategoriesAreIgnored() {
        #expect(DeepLink.destination(from: URL(string: "seferkidsfun://game/pong")!) == nil)
        #expect(DeepLink.destination(from: URL(string: "seferkidsfun://category/Unicorns")!) == nil)
    }
}

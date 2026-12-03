import SwiftUI
import Testing
@testable import KidsFun

struct BodyFigureTests {
    @Test func everyPartIsDrawnOnTheFigure() {
        for part in BodyPart.allCases {
            #expect(!BodyFigure.regions(of: part).isEmpty, "\(part.name) has no region")
        }
    }

    @Test func regionsStayInsideTheFigure() {
        for region in BodyFigure.regions {
            #expect(region.center.x - region.size.width / 2 >= 0)
            #expect(region.center.x + region.size.width / 2 <= BodyFigure.size.width)
            #expect(region.center.y + region.size.height / 2 <= BodyFigure.size.height)
        }
    }

    @Test func pairsAreTalkedAboutInThePlural() {
        #expect(BodyPart.nose.tapped == "That's your nose")
        #expect(BodyPart.ears.tapped == "Those are your ears")
        #expect(BodyPart.knees.prompt == "Touch your knees")
    }

    @Test func gamesCatalogIncludesBodyParts() {
        #expect(Game.bodyParts.category == .myBody)
        #expect(GameCategory.myBody.games == [.bodyParts])
    }
}

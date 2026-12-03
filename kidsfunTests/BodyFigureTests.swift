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

    private func tapped(_ x: Double, _ y: Double, scale: CGFloat = 300) -> BodyPart? {
        BodyFigure.region(at: CGPoint(x: x * scale, y: y * scale), scale: scale, minimumTarget: 64)?.part
    }

    @Test func tapsNearSmallPartsStillFindThem() {
        #expect(tapped(0.5, 0.46) == .nose)
        #expect(tapped(0.5, 0.46 + 0.07) == .mouth)
        #expect(tapped(0.40, 0.37) == .eyes)
        #expect(tapped(0.5 + 0.05, 0.47) == .nose)
        #expect(tapped(0.39, 1.52) == .knees)
    }

    @Test func largePartsAreFoundWhereTheyShow() {
        #expect(tapped(0.5, 0.97) == .tummy)
        #expect(tapped(0.5, 0.10) == .hair)
        #expect(tapped(0.5, 0.30) == .head)
        #expect(tapped(0.39, 1.40) == .legs)
        #expect(tapped(0.05, 0.05) == nil)
    }

    @Test func partsOfAPartCountAsIt() {
        #expect(BodyPart.legs.accepts(.knees))
        #expect(BodyPart.legs.accepts(.feet))
        #expect(BodyPart.arms.accepts(.hands))
        #expect(BodyPart.head.accepts(.nose))
        #expect(!BodyPart.knees.accepts(.legs))
        #expect(!BodyPart.nose.accepts(.mouth))
    }
}

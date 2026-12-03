import SwiftUI
import Testing
@testable import KidsFun

struct ShapeRoundTests {
    @Test func roundAlwaysContainsTheTargetOnce() {
        var generator = SystemRandomNumberGenerator()
        for target in ShapeKind.allCases {
            for count in 1...4 {
                let round = ShapeRound.make(target: target, choiceCount: count, using: &generator)
                #expect(round.choices.count == count)
                #expect(round.choices.filter { $0 == target }.count == 1)
                #expect(Set(round.choices).count == count)
            }
        }
    }

    @Test func everyShapeDrawsInsideItsSquare() {
        let square = CGRect(x: 0, y: 0, width: 100, height: 100)
        for kind in ShapeKind.allCases {
            let bounds = ShapeOutline(kind: kind).path(in: square).boundingRect
            #expect(!bounds.isEmpty, "\(kind) is empty")
            #expect(square.insetBy(dx: -1, dy: -1).contains(bounds), "\(kind) leaves its square")
        }
    }

    @Test func shapesHaveDistinctColors() {
        #expect(Set(ShapeKind.allCases.map { String(describing: $0.color) }).count == ShapeKind.allCases.count)
    }
}

import SwiftUI
import Testing
@testable import KidsFun

struct JigsawShapeTests {
    @Test func neighboringPiecesFitTogether() {
        for row in 0..<2 {
            #expect(JigsawEdges.piece(row: row, column: 0).right == JigsawEdges.piece(row: row, column: 1).left.mating)
            #expect(JigsawEdges.piece(row: row, column: 0).right != .flat)
        }
        for column in 0..<2 {
            #expect(JigsawEdges.piece(row: 0, column: column).bottom == JigsawEdges.piece(row: 1, column: column).top.mating)
            #expect(JigsawEdges.piece(row: 0, column: column).bottom != .flat)
        }
    }

    @Test func outsideOfThePictureIsFlat() {
        #expect(JigsawEdges.piece(row: 0, column: 0).top == .flat)
        #expect(JigsawEdges.piece(row: 0, column: 0).left == .flat)
        #expect(JigsawEdges.piece(row: 1, column: 1).bottom == .flat)
        #expect(JigsawEdges.piece(row: 1, column: 1).right == .flat)
    }

    @Test func tabsStayInsideThePaddedFrame() {
        let unit: CGFloat = 100
        let pad = JigsawShape.padding(unit: unit)
        let frame = CGRect(x: 0, y: 0, width: 200 + 2 * pad, height: unit + 2 * pad)
        for row in 0..<2 {
            for column in 0..<2 {
                let shape = JigsawShape(edges: .piece(row: row, column: column), unit: unit)
                let bounds = shape.path(in: frame).boundingRect
                #expect(frame.insetBy(dx: -0.5, dy: -0.5).contains(bounds), "piece \(row),\(column)")
            }
        }
    }

    @Test func aTabReachesOutAndABlankStaysIn() {
        let unit: CGFloat = 100
        let pad = JigsawShape.padding(unit: unit)
        let frame = CGRect(x: 0, y: 0, width: 200 + 2 * pad, height: unit + 2 * pad)
        let withTab = JigsawShape(edges: JigsawEdges(top: .tab, right: .flat, bottom: .flat, left: .flat), unit: unit)
        let withBlank = JigsawShape(edges: JigsawEdges(top: .blank, right: .flat, bottom: .flat, left: .flat), unit: unit)
        #expect(withTab.path(in: frame).boundingRect.minY < pad - 20)
        #expect(abs(withBlank.path(in: frame).boundingRect.minY - pad) < 1)
    }
}

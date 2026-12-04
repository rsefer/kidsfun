import CoreGraphics
import Testing
@testable import KidsFun

struct PuzzleFitTests {
    private let handheld = PuzzleFit.Metrics(gap: 12, rowSpacing: 32, boardSpacing: 32, numberHeight: 40, wordHeight: 66)
    private let television = PuzzleFit.Metrics(gap: 32, rowSpacing: 100, boardSpacing: 60, numberHeight: 64, wordHeight: 100, keepsArrowBelow: true)

    private let sizes: [CGSize] = [
        CGSize(width: 328, height: 600), CGSize(width: 360, height: 700), CGSize(width: 700, height: 300),
        CGSize(width: 820, height: 330), CGSize(width: 900, height: 1100), CGSize(width: 1180, height: 820),
        CGSize(width: 400, height: 400), CGSize(width: 1872, height: 880),
    ]

    @Test func everythingFitsTheSpaceGiven() {
        for (metrics, size) in sizes.map({ (handheld, $0) }) + sizes.map({ (television, $0) }) {
            let fit = PuzzleFit.best(in: size, metrics: metrics)
            let board = fit.board
            let pieces = fit.choices
            let rows = (PuzzleRound.choiceCount + fit.piecesPerRow - 1) / fit.piecesPerRow
            let piecesWidth = CGFloat(fit.piecesPerRow) * pieces.paddedCell.width + CGFloat(fit.piecesPerRow - 1) * metrics.gap
            let piecesHeight = CGFloat(rows) * (pieces.paddedCell.height + metrics.numberGap + metrics.numberHeight)
                + CGFloat(rows - 1) * metrics.rowSpacing

            #expect(piecesWidth <= size.width + 0.5)
            if fit.isBeside {
                #expect(board.board.width + metrics.boardSpacing + piecesWidth <= size.width + 0.5)
                let arrowRow = metrics.keepsArrowBelow ? metrics.stackSpacing + metrics.nextHeight : 0
                #expect(max(board.board.height, piecesHeight) + arrowRow <= size.height + 0.5)
            } else {
                #expect(board.board.width <= size.width + 0.5)
                #expect(board.board.height + metrics.stackSpacing + piecesHeight <= size.height + 0.5)
            }
            // Solved: board, word and arrow, stacked unless they sit beside the board.
            if !fit.isBeside || metrics.keepsArrowBelow {
                #expect(board.board.height + 2 * metrics.stackSpacing + metrics.wordHeight + metrics.nextHeight <= size.height + 0.5)
            } else {
                #expect(metrics.wordHeight + metrics.stackSpacing + metrics.nextHeight <= size.height + 0.5)
            }
        }
    }

    @Test func wideScreensPutPiecesBesideTheBoard() {
        #expect(PuzzleFit.best(in: CGSize(width: 1872, height: 880), metrics: television).isBeside)
        #expect(PuzzleFit.best(in: CGSize(width: 820, height: 330), metrics: handheld).isBeside)
    }

    @Test func tallScreensPutPiecesBelowTheBoard() {
        #expect(!PuzzleFit.best(in: CGSize(width: 328, height: 600), metrics: handheld).isBeside)
    }
}

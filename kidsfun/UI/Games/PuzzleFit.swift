import CoreGraphics

/// Sizes for a 2×2 picture: the whole board and each cell. Pieces are drawn in a frame one tab-depth larger than their
/// cell on every side, so the tabs have room.
struct PuzzleLayout {
    /// A padded piece is w/2 + 2 × 0.25 × 0.375w wide and 0.375w + 2 × 0.25 × 0.375w tall, for a layout of width w.
    static let paddedWidthFactor: CGFloat = 0.6875
    static let paddedHeightFactor: CGFloat = 0.5625

    let board: CGSize
    let cell: CGSize
    var piecesPerRow = 2

    init(width: CGFloat, piecesPerRow: Int = 2) {
        board = CGSize(width: width, height: width * 3 / 4)
        cell = CGSize(width: width / 2, height: width * 3 / 8)
        self.piecesPerRow = piecesPerRow
    }

    var unit: CGFloat { min(cell.width, cell.height) }
    var padding: CGFloat { JigsawShape.padding(unit: unit) }
    var paddedCell: CGSize { CGSize(width: cell.width + 2 * padding, height: cell.height + 2 * padding) }

    /// Where a piece's padded frame starts within the board.
    func origin(row: Int, column: Int) -> CGSize {
        CGSize(width: CGFloat(column) * cell.width - padding, height: CGFloat(row) * cell.height - padding)
    }
}

/// How the board and the answer pieces share the screen: the largest board and pieces that fit in the space given,
/// whether it's tall, wide or small. Picks between pieces beside the board, in two rows below it, or in one row below.
struct PuzzleFit: Equatable {
    struct Metrics {
        var gap: CGFloat
        var rowSpacing: CGFloat
        var boardSpacing: CGFloat
        /// Space between stacked parts of the screen.
        var stackSpacing: CGFloat = 28
        /// The number square under a piece, and the gap between it and the piece.
        var numberHeight: CGFloat
        var numberGap: CGFloat = 0
        var wordHeight: CGFloat
        var nextHeight: CGFloat = 88
        var maxBoardWidth: CGFloat = 1000
        /// With the pieces beside the board, whether the arrow keeps its own row below (Apple TV's focus likes it
        /// always there) or, once solved, takes the pieces' place beside the board along with the word.
        var keepsArrowBelow = false
    }

    let boardWidth: CGFloat
    let pieceWidth: CGFloat
    let piecesPerRow: Int
    let isBeside: Bool

    var board: PuzzleLayout { PuzzleLayout(width: boardWidth) }
    var choices: PuzzleLayout { PuzzleLayout(width: pieceWidth, piecesPerRow: piecesPerRow) }

    static func best(in size: CGSize, metrics m: Metrics, choiceCount: Int = PuzzleRound.choiceCount) -> PuzzleFit {
        var best: PuzzleFit?
        var bestScore: CGFloat = 0
        let numberBlock = m.numberHeight + m.numberGap
        let arrangements: [(perRow: Int, beside: Bool)] = [(2, true), (2, false), (choiceCount, false)]
        for arrangement in arrangements {
            let perRow = arrangement.perRow
            let rows = (choiceCount + perRow - 1) / perRow
            var boardWidth = min(size.width, m.maxBoardWidth)
            while boardWidth >= 60 {
                defer { boardWidth -= 2 }
                let boardHeight = boardWidth * 0.75
                // Once solved, the word and the arrow sit under the board, unless they take the pieces' place beside it.
                let solvedBelow = !arrangement.beside || m.keepsArrowBelow
                if solvedBelow {
                    guard boardHeight + 2 * m.stackSpacing + m.wordHeight + m.nextHeight <= size.height else { continue }
                }

                var pieceWidth: CGFloat
                if arrangement.beside {
                    let availableHeight = m.keepsArrowBelow ? size.height - m.stackSpacing - m.nextHeight : size.height
                    guard boardHeight <= availableHeight else { continue }
                    let fromWidth = (size.width - boardWidth - m.boardSpacing - m.gap * CGFloat(perRow - 1))
                        / (PuzzleLayout.paddedWidthFactor * CGFloat(perRow))
                    pieceWidth = min(fromWidth, fitHeight(availableHeight, rows: rows, metrics: m, numberBlock: numberBlock))
                } else {
                    let fromWidth = (size.width - m.gap * CGFloat(perRow - 1)) / (PuzzleLayout.paddedWidthFactor * CGFloat(perRow))
                    let availableHeight = size.height - boardHeight - m.stackSpacing
                    pieceWidth = min(fromWidth, fitHeight(availableHeight, rows: rows, metrics: m, numberBlock: numberBlock))
                }
                // Pieces never need to be bigger than the board's own cells.
                pieceWidth = min(pieceWidth, boardWidth)
                guard pieceWidth >= 60 else { continue }

                let score = boardWidth * pieceWidth
                if score > bestScore {
                    bestScore = score
                    best = PuzzleFit(boardWidth: boardWidth, pieceWidth: pieceWidth, piecesPerRow: perRow, isBeside: arrangement.beside)
                }
            }
        }
        // Nothing fits (a tiny window): the smallest below-the-board layout.
        return best ?? PuzzleFit(boardWidth: 120, pieceWidth: 80, piecesPerRow: 2, isBeside: false)
    }

    /// The widest layout whose `rows` rows of pieces and numbers fit in `height`.
    private static func fitHeight(_ height: CGFloat, rows: Int, metrics m: Metrics, numberBlock: CGFloat) -> CGFloat {
        let perRow = (height - m.rowSpacing * CGFloat(rows - 1)) / CGFloat(rows)
        return (perRow - numberBlock) / PuzzleLayout.paddedHeightFactor
    }
}

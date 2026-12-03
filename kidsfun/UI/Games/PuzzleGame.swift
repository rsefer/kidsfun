import SwiftUI

/// A picture with one piece missing and two pieces to pick from. One tap on the right one fills the gap; a wrong
/// one just wiggles. Nothing to drag.
struct PuzzleGame: View {
    let subjects: [Subject]
    @Environment(Speaker.self) private var speaker
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var deck: GameDeck<Subject>
    @State private var round: PuzzleRound?
    @State private var isSolved = false
    @FocusState private var focus: Focus?

    /// Where Apple TV's focus should sit: on a piece while choosing, on the arrow once solved.
    private enum Focus: Hashable {
        case piece(PuzzlePiece.ID)
        case next
    }
    @State private var wiggles: [PuzzlePiece.ID: Int] = [:]

    #if os(tvOS)
    private let maxBoardWidth: CGFloat = 520
    #else
    private let maxBoardWidth: CGFloat = 640
    #endif
    private let gap: CGFloat = 12

    init(subjects: [Subject]) {
        self.subjects = subjects
        _deck = State(initialValue: GameDeck(subjects))
    }

    var body: some View {
        GeometryReader { proxy in
            let layout = PuzzleLayout(width: min(proxy.size.width, maxBoardWidth), gap: gap)
            VStack(spacing: 28) {
                Spacer(minLength: 0)
                if let round {
                    board(for: round, layout: layout)
                    if isSolved {
                        Text(round.subject.name)
                            .font(.gameWord)
                            .minimumScaleFactor(0.5)
                            .lineLimit(1)
                    } else {
                        choices(for: round, layout: layout)
                    }
                }
                Spacer()
                GameNextButton(action: advance)
                    .focused($focus, equals: .next)
                    .opacity(isSolved ? 1 : 0)
                    .disabled(!isSolved)
            }
            .frame(maxWidth: .infinity)
        }
        .padding(PlatformMetrics.screenPadding)
        .task {
            if round == nil { advance() }
        }
    }

    private func board(for round: PuzzleRound, layout: PuzzleLayout) -> some View {
        VStack(spacing: gap) {
            ForEach(0..<PuzzleRound.size, id: \.self) { row in
                HStack(spacing: gap) {
                    ForEach(0..<PuzzleRound.size, id: \.self) { column in
                        if row == round.missing.row && column == round.missing.column && !isSolved {
                            RoundedRectangle(cornerRadius: 12)
                                .strokeBorder(.secondary.opacity(0.5), style: StrokeStyle(lineWidth: 4, dash: [10, 8]))
                                .frame(width: layout.cell.width, height: layout.cell.height)
                        } else {
                            PuzzlePieceView(piece: PuzzlePiece(subject: round.subject, row: row, column: column), layout: layout)
                        }
                    }
                }
            }
        }
    }

    private func choices(for round: PuzzleRound, layout: PuzzleLayout) -> some View {
        HStack(spacing: gap) {
            ForEach(round.choices) { piece in
                Button { choose(piece, in: round) } label: {
                    PuzzlePieceView(piece: piece, layout: layout)
                }
                .cardButtonStyle()
                .focused($focus, equals: .piece(piece.id))
                .wiggle(trigger: wiggles[piece.id, default: 0])
                .accessibilityLabel("Puzzle piece")
            }
        }
    }

    private func choose(_ piece: PuzzlePiece, in round: PuzzleRound) {
        if piece == round.missing {
            withAnimation(reduceMotion ? nil : .smooth(duration: 0.4)) { isSolved = true }
            moveFocus($focus, to: .next)
            Task { await speaker.say(round.subject.spokenName) }
        } else {
            wiggles[piece.id, default: 0] += 1
        }
    }

    private func advance() {
        guard let subject = deck.next() else { return }
        withAnimation(reduceMotion ? nil : .smooth(duration: 0.3)) {
            isSolved = false
            round = PuzzleRound.make(subject: subject, from: subjects)
        }
        moveFocus($focus, to: round?.choices.first.map { .piece($0.id) })
    }
}

/// Sizes for a 2×2 picture: the whole board and each cell (the gaps sit between cells).
private struct PuzzleLayout {
    let board: CGSize
    let cell: CGSize
    let gap: CGFloat

    init(width: CGFloat, gap: CGFloat) {
        self.gap = gap
        board = CGSize(width: width, height: width * 3 / 4)
        cell = CGSize(width: (width - gap) / 2, height: (width * 3 / 4 - gap) / 2)
    }
}

/// One quarter of a subject's photo.
private struct PuzzlePieceView: View {
    let piece: PuzzlePiece
    let layout: PuzzleLayout

    var body: some View {
        GameImage(subject: piece.subject)
            .frame(width: layout.board.width, height: layout.board.height)
            .background(.white)
            .clipped()
            // The full photo is laid out behind each piece and shifted; it must not catch taps meant for a neighbor.
            .allowsHitTesting(false)
            .offset(
                x: -CGFloat(piece.column) * (layout.cell.width + layout.gap),
                y: -CGFloat(piece.row) * (layout.cell.height + layout.gap)
            )
            .frame(width: layout.cell.width, height: layout.cell.height, alignment: .topLeading)
            .clipShape(.rect(cornerRadius: 12))
            .contentShape(.rect(cornerRadius: 12))
    }
}

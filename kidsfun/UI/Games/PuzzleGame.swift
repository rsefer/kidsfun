import SwiftUI

/// A picture with one piece missing and four pieces to pick from. One tap on the right one fills the gap; a wrong
/// one just wiggles. Nothing to drag.
struct PuzzleGame: View {
    let subjects: [Subject]
    @Environment(Speaker.self) private var speaker
    @Environment(Celebration.self) private var celebration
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
    private let metrics = PuzzleFit.Metrics(gap: 32, rowSpacing: 100, boardSpacing: 60, numberHeight: 64, wordHeight: 100, keepsArrowBelow: true)
    /// The puzzle wants every point it can get, so it keeps less margin than the other games.
    private let screenPadding: CGFloat = 24
    #else
    private let metrics = PuzzleFit.Metrics(gap: 12, rowSpacing: 32, boardSpacing: 32, numberHeight: 40, wordHeight: 66)
    private let screenPadding = PlatformMetrics.screenPadding
    #endif

    init(subjects: [Subject]) {
        self.subjects = subjects
        _deck = State(initialValue: GameDeck(subjects))
    }

    var body: some View {
        GeometryReader { proxy in
            let fit = PuzzleFit.best(in: proxy.size, metrics: metrics)
            let layout = fit.board
            let choiceLayout = fit.choices
            VStack(spacing: 28) {
                Spacer(minLength: 0)
                if let round {
                    if fit.isBeside {
                        HStack(spacing: metrics.boardSpacing) {
                            board(for: round, layout: layout)
                            if !isSolved {
                                choices(for: round, layout: choiceLayout)
                            } else if !metrics.keepsArrowBelow {
                                VStack(spacing: 28) {
                                    wordLabel(for: round)
                                    nextButton
                                }
                            }
                        }
                    } else {
                        board(for: round, layout: layout)
                        if !isSolved { choices(for: round, layout: choiceLayout) }
                    }
                    if isSolved && (!fit.isBeside || metrics.keepsArrowBelow) {
                        wordLabel(for: round)
                        // Handhelds bring the arrow in only once solved, so the pieces can use its room until then.
                        if !fit.isBeside { nextButton }
                    }
                }
                Spacer()
                if fit.isBeside && metrics.keepsArrowBelow {
                    nextButton
                        .opacity(isSolved ? 1 : 0)
                        .disabled(!isSolved)
                }
            }
            .frame(maxWidth: .infinity)
        }
        .padding(screenPadding)
        // When the chosen piece leaves, Apple TV re-picks focus on its own; steer it to the arrow, not the Close button.
        .defaultFocus($focus, isSolved ? .next : round?.choices.first.map { .piece($0.id) }, priority: .userInitiated)
        .task {
            if round == nil { advance() }
        }
    }

    private func wordLabel(for round: PuzzleRound) -> some View {
        Text(round.subject.name)
            .font(.gameWord)
            .minimumScaleFactor(0.5)
            .lineLimit(1)
    }

    private var nextButton: some View {
        GameNextButton(action: advance)
            .focused($focus, equals: .next)
    }

    /// The picture with no gaps: pieces sit edge to edge and the missing one shows as a piece-shaped hole.
    private func board(for round: PuzzleRound, layout: PuzzleLayout) -> some View {
        let missing = round.missing
        let hole = JigsawShape(edges: .piece(row: missing.row, column: missing.column), unit: layout.unit)
        return ZStack(alignment: .topLeading) {
            if !isSolved {
                hole.fill(.secondary.opacity(0.12))
                    .frame(width: layout.paddedCell.width, height: layout.paddedCell.height)
                    .offset(layout.origin(row: missing.row, column: missing.column))
            }
            ForEach(0..<PuzzleRound.size, id: \.self) { row in
                ForEach(0..<PuzzleRound.size, id: \.self) { column in
                    if isSolved || row != missing.row || column != missing.column {
                        PuzzlePieceView(piece: PuzzlePiece(subject: round.subject, row: row, column: column), layout: layout)
                            .allowsHitTesting(false)
                            .offset(layout.origin(row: row, column: column))
                    }
                }
            }
            if !isSolved {
                hole.stroke(.secondary.opacity(0.6), style: StrokeStyle(lineWidth: 4, lineJoin: .round, dash: [10, 8]))
                    .frame(width: layout.paddedCell.width, height: layout.paddedCell.height)
                    .offset(layout.origin(row: missing.row, column: missing.column))
                    .allowsHitTesting(false)
            }
        }
        .frame(width: layout.board.width, height: layout.board.height, alignment: .topLeading)
    }

    private func choices(for round: PuzzleRound, layout: PuzzleLayout) -> some View {
        let columns = Array(repeating: GridItem(.fixed(layout.paddedCell.width), spacing: metrics.gap), count: layout.piecesPerRow)
        return LazyVGrid(columns: columns, spacing: metrics.rowSpacing) {
            ForEach(Array(round.choices.enumerated()), id: \.element.id) { index, piece in
                Button { choose(piece, in: round) } label: {
                    VStack(spacing: metrics.numberGap) {
                        PuzzlePieceView(piece: piece, layout: layout)
                        NumberBadge(number: index + 1, color: round.badgeColors[index], side: metrics.numberHeight)
                    }
                }
                // The card style would clip the tabs and draw a rectangle behind the piece.
                .buttonStyle(PieceButtonStyle())
                .focused($focus, equals: .piece(piece.id))
                .wiggle(trigger: wiggles[piece.id, default: 0])
                .accessibilityLabel("Puzzle piece \(index + 1), \(round.badgeColors[index].name)")
            }
        }
    }

    private func choose(_ piece: PuzzlePiece, in round: PuzzleRound) {
        if piece == round.missing {
            withAnimation(reduceMotion ? nil : .smooth(duration: 0.4)) { isSolved = true }
            // The chosen pieces fade out over the animation; focus has to wait until they're gone.
            moveFocus($focus, to: .next, delay: .milliseconds(600))
            Task { await speaker.say(round.subject.spokenName) }
            celebration.fire()
        } else {
            wiggles[piece.id, default: 0] += 1
            Task { await speaker.sayIncorrect() }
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

/// One quarter of a subject's photo, cut like a jigsaw piece.
private struct PuzzlePieceView: View {
    let piece: PuzzlePiece
    let layout: PuzzleLayout

    var body: some View {
        let shape = JigsawShape(edges: .piece(row: piece.row, column: piece.column), unit: layout.unit)
        GameImage(subject: piece.subject)
            .frame(width: layout.board.width, height: layout.board.height)
            .background(.white)
            .clipped()
            // The full photo is laid out behind each piece and shifted; it must not catch taps meant for a neighbor.
            .allowsHitTesting(false)
            .offset(
                x: layout.padding - CGFloat(piece.column) * layout.cell.width,
                y: layout.padding - CGFloat(piece.row) * layout.cell.height
            )
            .frame(width: layout.paddedCell.width, height: layout.paddedCell.height, alignment: .topLeading)
            .clipShape(shape)
            .overlay { shape.stroke(.white.opacity(0.7), lineWidth: 1.5) }
            .contentShape(.interaction, shape)
            .contentShape(.hoverEffect, shape)
    }
}

/// Lifts a piece when it's focused (Apple TV) or pressed, following its outline rather than a rectangle behind it.
private struct PieceButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        PieceLabel(configuration: configuration)
    }

    private struct PieceLabel: View {
        let configuration: ButtonStyleConfiguration
        @Environment(\.isFocused) private var isFocused
        @Environment(\.accessibilityReduceMotion) private var reduceMotion

        var body: some View {
            configuration.label
                .scaleEffect(isFocused ? 1.1 : configuration.isPressed ? 0.96 : 1)
                .shadow(color: .black.opacity(isFocused ? 0.45 : 0), radius: 18, y: 10)
                .animation(reduceMotion ? nil : .snappy(duration: 0.18), value: isFocused)
                .animation(reduceMotion ? nil : .snappy(duration: 0.18), value: configuration.isPressed)
        }
    }
}

/// A number on a plain colored square, so a child can say "the red one" as well as "number one".
private struct NumberBadge: View {
    let number: Int
    let color: GameColor
    let side: CGFloat

    var body: some View {
        Text("\(number)")
            .font(.system(size: side * 0.62, weight: .bold, design: .rounded))
            // White is hard to read on the light colors.
            .foregroundStyle(color == .yellow || color == .orange ? Color.black.opacity(0.8) : .white)
            .frame(width: side, height: side)
            .background(color.color, in: .rect(cornerRadius: side * 0.2))
    }
}

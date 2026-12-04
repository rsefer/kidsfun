import SwiftUI

/// "Find the circle": a few big shapes, one right answer. A wrong tap just wiggles and names the shape tapped; the
/// right tap says so and shows the arrow. There's no score and no failing.
struct ShapesGame: View {
    @Environment(Speaker.self) private var speaker
    @Environment(Celebration.self) private var celebration
    @Environment(\.horizontalSizeClass) private var sizeClass
    @State private var deck = GameDeck(ShapeKind.allCases)
    @State private var round: ShapeRound?
    @State private var found = false
    @State private var wiggles: [ShapeKind: Int] = [:]
    @FocusState private var focus: Focus?

    /// Where Apple TV's focus should sit: on a shape while looking, on the arrow once found.
    private enum Focus: Hashable {
        case choice(ShapeKind)
        case next
    }

    private var choiceCount: Int { sizeClass == .compact ? 2 : 3 }

    var body: some View {
        VStack(spacing: 24) {
            Spacer(minLength: 0)
            if let round {
                Button {
                    Task { await speaker.say("Find the \(round.target.name)") }
                } label: {
                    Label("Find the \(round.target.name)", systemImage: "speaker.wave.2.fill")
                        .font(.gameWord)
                        .minimumScaleFactor(0.4)
                        .lineLimit(1)
                }
                .buttonStyle(.plain)
                .accessibilityHint("Says it again")

                choicesLayout(round)
                    .frame(maxWidth: 1200 * PlatformMetrics.gameContentScale)
            }
            Spacer()
            GameNextButton(action: advance)
                .focused($focus, equals: .next)
                .opacity(found ? 1 : 0)
                .disabled(!found)
        }
        .padding(PlatformMetrics.screenPadding)
        .task {
            if round == nil { advance() }
        }
        .task(id: round?.target) {
            if let round { await speaker.say("Find the \(round.target.name)") }
        }
    }

    private func choicesLayout(_ round: ShapeRound) -> some View {
        let layout = sizeClass == .compact ? AnyLayout(VStackLayout(spacing: 20)) : AnyLayout(HStackLayout(spacing: 28))
        return layout {
            ForEach(round.choices) { kind in
                Button { choose(kind, in: round) } label: {
                    ShapeTile(kind: kind, isAnswer: found && kind == round.target)
                }
                .cardButtonStyle()
                .focused($focus, equals: .choice(kind))
                .wiggle(trigger: wiggles[kind, default: 0])
                .accessibilityLabel(Text(kind.name.capitalized))
            }
        }
    }

    private func choose(_ kind: ShapeKind, in round: ShapeRound) {
        if kind == round.target {
            found = true
            moveFocus($focus, to: .next)
            Task { await speaker.sayCorrect() }
            celebration.fire()
        } else {
            wiggles[kind, default: 0] += 1
            Task { await speaker.sayIncorrect("That's a \(kind.name)") }
        }
    }

    private func advance() {
        guard let target = deck.next() else { return }
        found = false
        round = ShapeRound.make(target: target, choiceCount: choiceCount)
        moveFocus($focus, to: round?.choices.first.map { .choice($0) })
    }
}

/// A shape on a soft card, the same size as a photo card.
private struct ShapeTile: View {
    let kind: ShapeKind
    let isAnswer: Bool

    var body: some View {
        let corner = PlatformMetrics.cardCornerRadius * 1.5
        Color.clear
            .aspectRatio(4 / 3, contentMode: .fit)
            .overlay {
                ShapeOutline(kind: kind)
                    .fill(kind.color)
                    .aspectRatio(1, contentMode: .fit)
                    .padding(12)
            }
            .background(.white, in: .rect(cornerRadius: corner))
            .overlay {
                if isAnswer {
                    RoundedRectangle(cornerRadius: corner).strokeBorder(.green.opacity(0.6), lineWidth: 8)
                }
            }
    }
}

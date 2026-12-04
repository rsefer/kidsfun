import SwiftUI

/// "Find the Lion": a few pictures, one right answer. A wrong tap just wiggles and names what was tapped; the right
/// tap says so and shows the arrow. There's no score and no failing.
struct FindTheGame: View {
    let subjects: [Subject]
    @Environment(Speaker.self) private var speaker
    @Environment(Celebration.self) private var celebration
    @Environment(\.horizontalSizeClass) private var sizeClass
    @State private var deck: GameDeck<Subject>
    @State private var round: FindTheRound?
    @State private var found = false
    @FocusState private var focus: Focus?

    /// Where Apple TV's focus should sit: on a picture while looking, on the arrow once found.
    private enum Focus: Hashable {
        case choice(Subject.ID)
        case next
    }
    @State private var wiggles: [Subject.ID: Int] = [:]

    init(subjects: [Subject]) {
        self.subjects = subjects
        _deck = State(initialValue: GameDeck(subjects))
    }

    private var choiceCount: Int { sizeClass == .compact ? 2 : 3 }

    var body: some View {
        VStack(spacing: 24) {
            Spacer(minLength: 0)
            if let round {
                Button {
                    Task { await speaker.say("Find the \(round.target.spokenName)") }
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
        .task(id: round?.target.id) {
            if let round { await speaker.say("Find the \(round.target.spokenName)") }
        }
    }

    private func choicesLayout(_ round: FindTheRound) -> some View {
        let layout = sizeClass == .compact ? AnyLayout(VStackLayout(spacing: 20)) : AnyLayout(HStackLayout(spacing: 28))
        return layout {
            ForEach(round.choices) { subject in
                Button { choose(subject, in: round) } label: {
                    GamePhoto(subject: subject)
                        .overlay {
                            if found && subject == round.target {
                                RoundedRectangle(cornerRadius: PlatformMetrics.cardCornerRadius * 1.5)
                                    .strokeBorder(.green.opacity(0.6), lineWidth: 8)
                            }
                        }
                }
                .cardButtonStyle()
                .focused($focus, equals: .choice(subject.id))
                .wiggle(trigger: wiggles[subject.id, default: 0])
                .accessibilityLabel(Text(subject.name))
            }
        }
    }

    private func choose(_ subject: Subject, in round: FindTheRound) {
        if subject == round.target {
            found = true
            moveFocus($focus, to: .next)
            Task { await speaker.sayCorrect() }
            celebration.fire()
        } else {
            wiggles[subject.id, default: 0] += 1
            Task { await speaker.sayIncorrect("That's a \(subject.spokenName)") }
        }
    }

    private func advance() {
        guard let target = deck.next() else { return }
        found = false
        round = FindTheRound.make(target: target, from: subjects, choiceCount: choiceCount)
        moveFocus($focus, to: round?.choices.first.map { .choice($0.id) })
    }
}

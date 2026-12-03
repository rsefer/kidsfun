import SwiftUI

/// One big picture at a time. It says its name when it appears, and again whenever it is tapped.
struct SayTheNameGame: View {
    let subjects: [Subject]
    @Environment(Speaker.self) private var speaker
    @State private var deck: GameDeck<Subject>
    @State private var current: Subject?

    init(subjects: [Subject]) {
        self.subjects = subjects
        _deck = State(initialValue: GameDeck(subjects))
    }

    var body: some View {
        VStack(spacing: 24) {
            Spacer(minLength: 0)
            if let current {
                Button {
                    Task { await speaker.say(current.spokenName) }
                } label: {
                    GamePhoto(subject: current)
                }
                .cardButtonStyle()
                .frame(maxWidth: 760 * PlatformMetrics.gameContentScale)
                .accessibilityLabel(Text(current.name))
                .accessibilityHint("Says the name")

                Text(current.name)
                    .font(.gameWord)
                    .minimumScaleFactor(0.5)
                    .lineLimit(1)
            }
            Spacer()
            GameNextButton(action: advance)
        }
        .padding(PlatformMetrics.screenPadding)
        .task {
            if current == nil { advance() }
        }
        .task(id: current?.id) {
            if let current { await speaker.say(current.spokenName) }
        }
    }

    private func advance() {
        current = deck.next()
    }
}

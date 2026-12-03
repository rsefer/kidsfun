import SwiftUI

/// A soft cover hides a picture. One tap lifts it: "Peekaboo!" and the name. The arrow hides the next one.
struct PeekabooGame: View {
    let subjects: [Subject]
    @Environment(Speaker.self) private var speaker
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var deck: GameDeck<Subject>
    @State private var current: Subject?
    @State private var isRevealed = false

    init(subjects: [Subject]) {
        self.subjects = subjects
        _deck = State(initialValue: GameDeck(subjects))
    }

    @FocusState private var focus: Focus?

    /// Where Apple TV's focus should sit: on the cover until it's lifted, then on the arrow.
    private enum Focus: Hashable {
        case cover
        case next
    }

    var body: some View {
        VStack(spacing: 24) {
            Spacer(minLength: 0)
            if let current {
                ZStack {
                    GamePhoto(subject: current)
                        .opacity(isRevealed ? 1 : 0)
                    if !isRevealed {
                        cover
                    }
                }
                .frame(maxWidth: 760 * PlatformMetrics.gameContentScale)

                Text(isRevealed ? current.name : "Where is it?")
                    .font(.gameWord)
                    .minimumScaleFactor(0.5)
                    .lineLimit(1)
                    .foregroundStyle(isRevealed ? .primary : .secondary)
                    .contentTransition(.opacity)
            }
            Spacer()
            GameNextButton(action: advance)
                .focused($focus, equals: .next)
                .opacity(isRevealed ? 1 : 0)
                .disabled(!isRevealed)
        }
        .padding(PlatformMetrics.screenPadding)
        .task {
            if current == nil { advance() }
        }
    }

    private var cover: some View {
        Button(action: reveal) {
            Color.clear
                .aspectRatio(4 / 3, contentMode: .fit)
                .overlay {
                    ZStack {
                        LinearGradient(colors: [.indigo.opacity(0.55), .teal.opacity(0.55)], startPoint: .topLeading, endPoint: .bottomTrailing)
                        Image(systemName: "questionmark")
                            .font(.system(size: 120, weight: .bold, design: .rounded))
                            .foregroundStyle(.white.opacity(0.85))
                    }
                }
                .clipShape(.rect(cornerRadius: PlatformMetrics.cardCornerRadius * 1.5))
        }
        .cardButtonStyle()
        .focused($focus, equals: .cover)
        .accessibilityLabel("Hidden picture")
        .accessibilityHint("Lifts the cover")
        .transition(.scale(scale: 1.08).combined(with: .opacity))
    }

    private func reveal() {
        guard let current, !isRevealed else { return }
        withAnimation(reduceMotion ? nil : .smooth(duration: 0.45)) {
            isRevealed = true
        }
        moveFocus($focus, to: .next)
        Task { await speaker.say("Peekaboo! \(current.spokenName)!") }
    }

    private func advance() {
        withAnimation(reduceMotion ? nil : .smooth(duration: 0.3)) {
            isRevealed = false
            current = deck.next()
        }
        moveFocus($focus, to: .cover)
    }
}

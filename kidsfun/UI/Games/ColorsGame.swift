import SwiftUI

/// One big color at a time. Tap it to hear its name; the arrow shows another.
struct ColorsGame: View {
    @Environment(Speaker.self) private var speaker
    @State private var deck = GameDeck(GameColor.allCases)
    @State private var current: GameColor?

    var body: some View {
        VStack(spacing: 28) {
            Spacer(minLength: 0)
            if let current {
                Button {
                    Task { await speaker.say(current.name) }
                } label: {
                    RoundedRectangle(cornerRadius: PlatformMetrics.cardCornerRadius * 1.5)
                        .fill(current.color)
                        .overlay {
                            RoundedRectangle(cornerRadius: PlatformMetrics.cardCornerRadius * 1.5)
                                .strokeBorder(.secondary.opacity(0.35), lineWidth: 2)
                        }
                        .aspectRatio(4 / 3, contentMode: .fit)
                }
                .cardButtonStyle()
                .frame(maxWidth: 640 * PlatformMetrics.gameContentScale)
                .accessibilityLabel(Text(current.name))
                .accessibilityHint("Says the color")

                Text(current.name)
                    .font(.gameWord)
            }
            Spacer()
            GameNextButton(action: advance)
        }
        .padding(PlatformMetrics.screenPadding)
        .task {
            if current == nil { advance() }
        }
        .task(id: current) {
            if let current { await speaker.say(current.name) }
        }
    }

    private func advance() {
        current = deck.next()
    }
}

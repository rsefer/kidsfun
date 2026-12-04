import SwiftUI

/// Some stars (or hearts, leaves…). Each tap counts one aloud, "one, two, three…", and shows its number. When
/// they're all counted it says the total. The arrow starts a new round with a different amount.
struct CountingGame: View {
    @Environment(Speaker.self) private var speaker
    @Environment(Celebration.self) private var celebration
    @Environment(\.horizontalSizeClass) private var sizeClass
    @State private var deck = GameDeck(Array(CountingRound.range))
    @State private var round: CountingRound?
    @State private var counted: [Int: Int] = [:]

    #if os(tvOS)
    private let itemSize: CGFloat = 220
    private let spacing: CGFloat = 48
    #else
    private let itemSize: CGFloat = 92
    private let spacing: CGFloat = 16
    #endif

    private var isComplete: Bool { counted.count == round?.count }

    var body: some View {
        VStack(spacing: 28) {
            Spacer(minLength: 0)
            if let round {
                items(for: round)

                Text(isComplete ? round.summary.capitalized : "Tap to count")
                    .font(.gameWord)
                    .minimumScaleFactor(0.5)
                    .lineLimit(1)
                    .foregroundStyle(isComplete ? .primary : .secondary)
            }
            Spacer()
            GameNextButton(action: advance)
        }
        .padding(PlatformMetrics.screenPadding)
        .task {
            if round == nil { advance() }
        }
    }

    private func items(for round: CountingRound) -> some View {
        let columnCount = min(round.count, sizeClass == .compact ? 3 : 5)
        let columns = Array(repeating: GridItem(.fixed(itemSize), spacing: spacing), count: columnCount)
        return LazyVGrid(columns: columns, spacing: spacing) {
            ForEach(0..<round.count, id: \.self) { index in
                Button { tap(index, in: round) } label: {
                    ZStack {
                        Image(systemName: round.item.symbol)
                            .font(.system(size: itemSize * 0.62))
                            .foregroundStyle(counted[index] == nil ? Color.orange.opacity(0.85) : Color.teal.opacity(0.85))
                        if let number = counted[index] {
                            Text("\(number)")
                                .font(.system(size: itemSize * 0.3, weight: .bold, design: .rounded))
                                .foregroundStyle(.white)
                        }
                    }
                    .frame(width: itemSize, height: itemSize)
                }
                .cardButtonStyle()
                .accessibilityLabel(Text(counted[index].map { "\($0)" } ?? round.item.name(count: 1)))
            }
        }
    }

    private func tap(_ index: Int, in round: CountingRound) {
        guard counted[index] == nil else { return }
        let number = counted.count + 1
        counted[index] = number
        if number == round.count { celebration.fire() }
        Task {
            await speaker.say(CountingRound.word(for: number))
            if number == round.count, counted.count == round.count {
                await speaker.say(round.summary)
            }
        }
    }

    private func advance() {
        guard let count = deck.next() else { return }
        counted = [:]
        round = CountingRound(count: count, item: CountingItem.allCases.randomElement() ?? .star)
    }
}

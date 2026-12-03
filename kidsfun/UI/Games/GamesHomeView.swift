import SwiftUI

/// The Games tab: one big, friendly tile per game. Each game opens full screen so the tab bar can't be tapped by accident.
struct GamesHomeView: View {
    @State private var activeGame: Game?
    @Environment(PhotoCatalog.self) private var catalog

    private let columns = [
        GridItem(
            .adaptive(minimum: PlatformMetrics.gridMinimum, maximum: PlatformMetrics.gridMaximum),
            spacing: PlatformMetrics.gridSpacing
        )
    ]

    var body: some View {
        NavigationStack {
            ScrollView {
                if Game.allCases.isEmpty {
                    ContentUnavailableView("No Games Yet", systemImage: "gamecontroller")
                } else {
                    LazyVGrid(columns: columns, spacing: PlatformMetrics.gridSpacing) {
                        ForEach(Game.allCases) { game in
                            GameCard(game: game) { activeGame = game }
                        }
                    }
                    .padding(PlatformMetrics.screenPadding)
                }
            }
            .task { await catalog.loadIfNeeded() }
        }
        .fullScreenCover(item: $activeGame) { game in
            GameContainer {
                game.makeView()
            }
        }
    }
}

private struct GameCard: View {
    let game: Game
    let action: () -> Void

    #if os(tvOS)
    private static let symbolSize: CGFloat = 64
    private static let titleSize: CGFloat = 38
    #else
    private static let symbolSize: CGFloat = 40
    private static let titleSize: CGFloat = 21
    #endif

    var body: some View {
        Button(action: action) {
            // Size the tile first, then lay the content over it, so every tile is exactly the same size.
            Color.clear
                .aspectRatio(4 / 3, contentMode: .fit)
                .overlay {
                    VStack(spacing: 8) {
                        Image(systemName: game.systemImage)
                            .font(.system(size: Self.symbolSize))
                            .symbolRenderingMode(.hierarchical)
                        Text(game.title)
                            .font(.system(size: Self.titleSize, weight: .bold, design: .rounded))
                            .minimumScaleFactor(0.6)
                            .lineLimit(2)
                            .multilineTextAlignment(.center)
                    }
                    .foregroundStyle(.white)
                    .padding(.horizontal, 12)
                }
                .background(game.tint.gradient, in: .rect(cornerRadius: PlatformMetrics.cardCornerRadius))
        }
        .cardButtonStyle()
        .accessibilityLabel(Text(game.title))
    }
}

#Preview {
    GamesHomeView()
        .environment(PhotoCatalog())
}

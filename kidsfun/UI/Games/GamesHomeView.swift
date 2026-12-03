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
                Text(game.title) // Each game replaces this with its own view.
            }
        }
    }
}

private struct GameCard: View {
    let game: Game
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 12) {
                Image(systemName: game.systemImage)
                    .font(.system(size: 52))
                    .symbolRenderingMode(.hierarchical)
                Text(game.title)
                    .font(.title2.bold())
                    .fontDesign(.rounded)
                    .multilineTextAlignment(.center)
            }
            .foregroundStyle(.white)
            .padding()
            .frame(maxWidth: .infinity)
            .aspectRatio(4 / 3, contentMode: .fit)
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

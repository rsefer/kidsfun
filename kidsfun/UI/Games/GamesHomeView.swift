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
                            TileCard(title: game.title, systemImage: game.systemImage, tint: game.tint) { activeGame = game }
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

#Preview {
    GamesHomeView()
        .environment(PhotoCatalog())
}

import SwiftUI

/// The Games tab: one big, friendly tile per game. Each game opens full screen so the tab bar can't be tapped by accident.
struct GamesHomeView: View {
    @Binding var activeGame: Game?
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
                        ForEach(GameCategory.allCases) { category in
                            Section {
                                ForEach(category.games) { game in
                                    TileCard(title: game.title, systemImage: game.systemImage, tint: game.tint) { activeGame = game }
                                }
                            } header: {
                                CategoryHeading(title: category.title)
                            }
                        }
                    }
                    .padding(PlatformMetrics.screenPadding)
                }
            }
            .appBackground()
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
    GamesHomeView(activeGame: .constant(nil))
        .environment(PhotoCatalog())
}

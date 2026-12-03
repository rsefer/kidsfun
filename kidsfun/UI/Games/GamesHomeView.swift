import SwiftUI

/// The Games tab: one big, friendly tile per game. Each game opens full screen so the tab bar can't be tapped by accident.
struct GamesHomeView: View {
    @State private var activeGame: Game?
    @Environment(PhotoCatalog.self) private var catalog

    /// Game tiles are bigger than photo cards so the titles never get squeezed: one column on iPhone.
    #if os(tvOS)
    private let columns = [GridItem(.adaptive(minimum: 480, maximum: 640), spacing: PlatformMetrics.gridSpacing)]
    #else
    private let columns = [GridItem(.adaptive(minimum: 280, maximum: 460), spacing: PlatformMetrics.gridSpacing)]
    #endif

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
    private static let symbolSize: CGFloat = 96
    private static let titleSize: CGFloat = 52
    #else
    private static let symbolSize: CGFloat = 72
    private static let titleSize: CGFloat = 36
    #endif

    var body: some View {
        Button(action: action) {
            VStack(spacing: 14) {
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
            .padding()
            .frame(maxWidth: .infinity)
            .aspectRatio(3 / 2, contentMode: .fit)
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

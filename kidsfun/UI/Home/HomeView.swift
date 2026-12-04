import SwiftUI

/// The landing screen: one big card for each section of the app (Settings is for parents, so it isn't one).
struct HomeView: View {
    let onSelect: (FunMode) -> Void

    @Environment(PhotoCatalog.self) private var catalog
    @Environment(\.horizontalSizeClass) private var sizeClass

    #if os(tvOS)
    private let maxWidth: CGFloat = 1000
    #else
    private let maxWidth: CGFloat = 720
    #endif

    /// One full-width card per row on a phone held upright; two side by side everywhere else.
    private var columns: [GridItem] {
        Array(
            repeating: GridItem(.flexible(), spacing: PlatformMetrics.gridSpacing),
            count: sizeClass == .compact ? 1 : 2
        )
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVGrid(columns: columns, spacing: PlatformMetrics.gridSpacing) {
                    ForEach(FunMode.allCases) { mode in
                        card(for: mode)
                    }
                }
                .frame(maxWidth: maxWidth)
                .padding(PlatformMetrics.screenPadding)
                .frame(maxWidth: .infinity)
            }
            .defaultScrollAnchor(.center)
            .appBackground()
            .task { await catalog.loadIfNeeded() }
        }
    }

    @ViewBuilder
    private func card(for mode: FunMode) -> some View {
        switch mode {
        case .photos:
            HomeCard(title: mode.title, tint: mode.tint, action: { onSelect(mode) }) { PhotoMosaic() }
        case .games:
            HomeCard(title: mode.title, tint: mode.tint, action: { onSelect(mode) }) { GameIconMosaic() }
        case .artwork:
            HomeCard(title: mode.title, tint: mode.tint, action: { onSelect(mode) }) { StickerMosaic() }
        }
    }
}

#Preview {
    HomeView { _ in }
        .environment(PhotoCatalog())
}

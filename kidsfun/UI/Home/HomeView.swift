import SwiftUI

/// The landing screen: one big card for each section of the app (Settings is for parents, so it isn't one).
struct HomeView: View {
    let onSelect: (FunMode) -> Void

    #if os(tvOS)
    private let maxWidth: CGFloat = 1000
    #else
    private let maxWidth: CGFloat = 720
    #endif

    private let columns = Array(
        repeating: GridItem(.flexible(), spacing: PlatformMetrics.gridSpacing),
        count: 2
    )

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVGrid(columns: columns, spacing: PlatformMetrics.gridSpacing) {
                    ForEach(FunMode.allCases) { mode in
                        TileCard(title: mode.title, systemImage: mode.systemImage, tint: mode.tint, prominence: .large) {
                            onSelect(mode)
                        }
                    }
                }
                .frame(maxWidth: maxWidth)
                .padding(PlatformMetrics.screenPadding)
                .frame(maxWidth: .infinity)
            }
            .defaultScrollAnchor(.center)
        }
    }
}

#Preview {
    HomeView { _ in }
}

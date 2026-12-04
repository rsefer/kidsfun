import SwiftUI

/// The default screen: a headed, searchable grid of subjects per category. Tapping one starts its slideshow; a heading's Play All mixes the whole category.
struct PhotosHomeView: View {
    @Environment(PhotoCatalog.self) private var catalog
    /// Owned by `RootView` so a link (e.g. from the Top Shelf) can open a slideshow too.
    @Binding var selectedSource: SlideshowSource?
    @State private var searchText = ""
    @Environment(AppSettings.self) private var settings

    private let columns = [
        GridItem(
            .adaptive(minimum: PlatformMetrics.gridMinimum, maximum: PlatformMetrics.gridMaximum),
            spacing: PlatformMetrics.gridSpacing
        )
    ]

    private var visibleCategories: [PhotoCategory] {
        catalog.categories(matching: searchText).filter(settings.isVisible)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVGrid(columns: columns, spacing: PlatformMetrics.gridSpacing) {
                    ForEach(visibleCategories) { category in
                        Section {
                            ForEach(category.subjects) { subject in
                                SubjectCard(subject: subject, imageURL: catalog.leadImages[subject.id]) {
                                    selectedSource = .subject(subject)
                                }
                            }
                        } header: {
                            CategoryHeading(title: category.title) { selectedSource = .category(category) }
                        }
                    }
                }
                .padding(PlatformMetrics.screenPadding)
                .animation(.default, value: searchText)

                if visibleCategories.isEmpty {
                    ContentUnavailableView.search(text: searchText)
                }

                if let message = catalog.failureMessage, catalog.leadImages.isEmpty {
                    ContentUnavailableView {
                        Label("Can't Load Photos", systemImage: "wifi.slash")
                    } description: {
                        Text(message)
                    } actions: {
                        Button("Try Again") { Task { await catalog.load() } }
                    }
                }
            }
            .appBackground()
            .searchable(text: $searchText, prompt: "Search")
            .task { await catalog.load() }
            .refreshable { await catalog.load() }
        }
        .fullScreenCover(item: $selectedSource) { source in
            SlideshowView(source: source)
        }
    }
}

#Preview {
    PhotosHomeView(selectedSource: .constant(nil))
        .environment(AppSettings())
        .environment(PhotoCatalog())
}

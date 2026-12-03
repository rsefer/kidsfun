import SwiftUI

/// The default screen: a headed, searchable grid of subjects per category. Tapping one starts its slideshow.
struct PhotosHomeView: View {
    @State private var catalog = PhotoCatalog()
    @State private var selectedSubject: Subject?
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
                                    selectedSubject = subject
                                }
                            }
                        } header: {
                            CategoryHeading(title: category.title)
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
            .searchable(text: $searchText, prompt: "Search")
            .task { await catalog.load() }
            .refreshable { await catalog.load() }
        }
        .fullScreenCover(item: $selectedSubject) { subject in
            SlideshowView(subject: subject)
        }
    }
}

#Preview {
    PhotosHomeView()
        .environment(AppSettings())
}

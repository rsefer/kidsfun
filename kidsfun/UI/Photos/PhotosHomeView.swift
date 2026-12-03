import SwiftUI

/// The default screen: a grid of animals. Tapping one starts its slideshow.
struct PhotosHomeView: View {
    @State private var catalog = AnimalCatalog()
    @State private var selectedAnimal: Animal?

    private let columns = [
        GridItem(
            .adaptive(minimum: PlatformMetrics.gridMinimum, maximum: PlatformMetrics.gridMaximum),
            spacing: PlatformMetrics.gridSpacing
        )
    ]

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVGrid(columns: columns, spacing: PlatformMetrics.gridSpacing) {
                    ForEach(catalog.animals) { animal in
                        AnimalCard(animal: animal, imageURL: catalog.leadImages[animal.id]) {
                            selectedAnimal = animal
                        }
                    }
                }
                .padding(PlatformMetrics.screenPadding)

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
            .navigationTitle(FunMode.photos.title)
            .task { await catalog.load() }
            .refreshable { await catalog.load() }
        }
        .fullScreenCover(item: $selectedAnimal) { animal in
            SlideshowView(animal: animal)
        }
    }
}

#Preview {
    PhotosHomeView()
}

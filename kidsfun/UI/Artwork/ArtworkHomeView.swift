import SwiftUI

/// The Artwork tab: every picture the child has made, with a big tile at the front for starting a new one.
struct ArtworkHomeView: View {
    @Environment(ArtworkStore.self) private var store
    @State private var choosingBackground = false
    @State private var editing: EditingArtwork?
    @State private var deleting: Artwork.ID?

    private struct EditingArtwork: Identifiable {
        let id: Artwork.ID
    }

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
                    TileCard(title: "New Artwork", systemImage: "plus", tint: .pink) { choosingBackground = true }
                    ForEach(store.artworks) { artwork in
                        Button { editing = EditingArtwork(id: artwork.id) } label: {
                            ArtworkCanvas(artwork: artwork)
                                .clipShape(.rect(cornerRadius: PlatformMetrics.cardCornerRadius, style: .continuous))
                                .overlay {
                                    RoundedRectangle(cornerRadius: PlatformMetrics.cardCornerRadius, style: .continuous)
                                        .strokeBorder(Theme.border, lineWidth: 1)
                                }
                                .shadow(color: .black.opacity(0.1), radius: 8, y: 4)
                        }
                        .cardButtonStyle()
                        .accessibilityHint("Opens this artwork")
                        .contextMenu {
                            Button("Delete", systemImage: "trash", role: .destructive) { deleting = artwork.id }
                        }
                    }
                }
                .padding(PlatformMetrics.screenPadding)
            }
            .appBackground()
        }
        .sheet(isPresented: $choosingBackground) {
            BackgroundPickerView(title: "Pick a Background", selected: nil) { background in
                choosingBackground = false
                editing = EditingArtwork(id: store.create(background: background))
            }
        }
        .fullScreenCover(item: $editing) { editing in
            ArtworkEditorView(artworkID: editing.id)
        }
        .confirmationDialog("Delete this artwork?", isPresented: Binding(get: { deleting != nil }, set: { if !$0 { deleting = nil } }), titleVisibility: .visible) {
            Button("Delete", role: .destructive) {
                if let deleting { store.delete(deleting) }
                deleting = nil
            }
        }
    }
}

/// A grid of every background to choose from, blank paper first.
struct BackgroundPickerView: View {
    let title: LocalizedStringKey
    /// The background already in use, marked with a check when changing one.
    let selected: ArtworkBackground?
    let onPick: (ArtworkBackground) -> Void
    @Environment(\.dismiss) private var dismiss

    private let columns = [GridItem(.adaptive(minimum: 150, maximum: 320), spacing: PlatformMetrics.gridSpacing)]

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVGrid(columns: columns, spacing: PlatformMetrics.gridSpacing) {
                    ForEach(ArtworkBackground.allCases) { background in
                        Button { onPick(background) } label: {
                            VStack(spacing: 8) {
                                ArtworkBackgroundView(background: background)
                                    .aspectRatio(ArtworkLayout.aspectRatio, contentMode: .fit)
                                    .clipShape(.rect(cornerRadius: PlatformMetrics.cardCornerRadius, style: .continuous))
                                    .overlay {
                                        RoundedRectangle(cornerRadius: PlatformMetrics.cardCornerRadius, style: .continuous)
                                            .strokeBorder(selected == background ? Theme.accent : Theme.border, lineWidth: selected == background ? 4 : 1)
                                    }
                                Text(background.title)
                                    .font(.headline)
                                    .fontDesign(.rounded)
                                    .foregroundStyle(.primary)
                            }
                        }
                        .cardButtonStyle()
                        .accessibilityLabel(Text(background.title))
                        .accessibilityAddTraits(selected == background ? .isSelected : [])
                    }
                }
                .padding(PlatformMetrics.screenPadding)
            }
            .appBackground()
            .navigationTitle(title)
            #if !os(tvOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
    }
}

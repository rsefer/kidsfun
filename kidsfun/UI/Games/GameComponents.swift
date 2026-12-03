import Kingfisher
import SwiftUI

/// Waits for the lead photos (shared with the Photos tab) and hands the pictured subjects to a game.
struct SubjectGameHost<Content: View>: View {
    @ViewBuilder let content: ([Subject]) -> Content
    @Environment(PhotoCatalog.self) private var catalog

    var body: some View {
        let subjects = catalog.gameSubjects
        if !subjects.isEmpty {
            content(subjects)
        } else if catalog.isLoading || catalog.failureMessage == nil {
            ProgressView().controlSize(.large)
                .task { await catalog.loadIfNeeded() }
        } else {
            ContentUnavailableView {
                Label("Can't Load Pictures", systemImage: "wifi.slash")
            } description: {
                Text(catalog.failureMessage ?? "")
            } actions: {
                Button("Try Again") { Task { await catalog.load() } }
            }
        }
    }
}

/// A subject's lead photo, large and rounded.
struct GamePhoto: View {
    let subject: Subject
    @Environment(PhotoCatalog.self) private var catalog

    var body: some View {
        Color.clear
            .aspectRatio(4 / 3, contentMode: .fit)
            .overlay {
                if let url = catalog.leadImages[subject.id] {
                    KFImage(url)
                        .placeholder { PhotoPlaceholder() }
                        .fade(duration: 0.25)
                        .resizable()
                        .scaledToFill()
                } else {
                    PhotoPlaceholder()
                }
            }
            .clipShape(.rect(cornerRadius: PlatformMetrics.cardCornerRadius * 1.5))
    }
}

/// The one big "next" button games share: a single, forgiving target.
struct GameNextButton: View {
    var systemImage = "arrow.right"
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(.system(size: 34, weight: .bold))
                .frame(width: 88, height: 88)
        }
        .buttonStyle(.glass)
        .buttonBorderShape(.circle)
        .accessibilityLabel("Next")
    }
}

extension Font {
    /// The big friendly word a game shows under its picture.
    static var gameWord: Font {
        #if os(tvOS)
        .system(size: 80, weight: .bold, design: .rounded)
        #else
        .system(size: 52, weight: .bold, design: .rounded)
        #endif
    }
}

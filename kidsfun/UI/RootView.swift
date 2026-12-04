import SwiftUI
#if os(tvOS)
import TVServices
#endif

/// Main navigation: a tab bar (Liquid Glass on iPhone and iPad, top bar on Apple TV) with Home, Photos, Games and Settings.
struct RootView: View {
    private enum Tab: Hashable {
        case home, photos, games, artwork, settings
    }

    @State private var selection = Tab.home
    @State private var selectedSource: SlideshowSource?
    @State private var activeGame: Game?
    @State private var settings: AppSettings
    @State private var settingsLock = SettingsLock()
    @State private var speaker: Speaker
    @State private var catalog = PhotoCatalog()
    @State private var artworkStore = ArtworkStore()
    @Environment(\.scenePhase) private var scenePhase

    init() {
        let settings = AppSettings()
        _settings = State(initialValue: settings)
        _speaker = State(initialValue: Speaker(settings: settings))
    }

    var body: some View {
        TabView(selection: $selection) {
            SwiftUI.Tab("Home", systemImage: "house", value: Tab.home) {
                HomeView { mode in
                    selection = tab(for: mode)
                }
                .refreshesOnHotReload()
            }
            SwiftUI.Tab(String(localized: FunMode.photos.title), systemImage: FunMode.photos.systemImage, value: Tab.photos) {
                PhotosHomeView(selectedSource: $selectedSource)
                    .refreshesOnHotReload()
            }
            SwiftUI.Tab(String(localized: FunMode.games.title), systemImage: FunMode.games.systemImage, value: Tab.games) {
                GamesHomeView(activeGame: $activeGame)
                    .refreshesOnHotReload()
            }
            SwiftUI.Tab(String(localized: FunMode.artwork.title), systemImage: FunMode.artwork.systemImage, value: Tab.artwork) {
                ArtworkHomeView()
                    .refreshesOnHotReload()
            }
            SwiftUI.Tab("Settings", systemImage: "gearshape", value: Tab.settings) {
                SettingsView()
                    .refreshesOnHotReload()
            }
        }
        .tint(Theme.accent)
        .environment(settings)
        .environment(settingsLock)
        .environment(speaker)
        .environment(catalog)
        .environment(artworkStore)
        .onOpenURL { url in
            switch DeepLink.destination(from: url) {
            case .subject(let subject):
                selection = .photos
                selectedSource = .subject(subject)
            case .category(let category):
                selection = .photos
                selectedSource = .category(category)
            case .game(let game):
                selection = .games
                activeGame = game
            case nil:
                break
            }
        }
        .onChange(of: selectedSource) {
            switch selectedSource {
            case .subject(let subject): recordRecent(.subject(subject))
            case .category(let category): recordRecent(.category(category))
            case nil: break
            }
        }
        .onChange(of: activeGame) {
            if let activeGame { recordRecent(.game(activeGame)) }
        }
        .onChange(of: scenePhase) {
            if scenePhase == .background { settingsLock.lock() }
        }
    }

    /// Remembers what was opened for the Apple TV Top Shelf's Recently Viewed row and asks it to refresh.
    private func recordRecent(_ destination: DeepLink.Destination) {
        RecentsStore().record(destination)
        #if os(tvOS)
        TVTopShelfContentProvider.topShelfContentDidChange()
        #endif
    }

    private func tab(for mode: FunMode) -> Tab {
        switch mode {
        case .photos: .photos
        case .games: .games
        case .artwork: .artwork
        }
    }
}

#Preview {
    RootView()
}

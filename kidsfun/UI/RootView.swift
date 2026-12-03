import SwiftUI

/// Main navigation: a tab bar (Liquid Glass on iPhone and iPad, top bar on Apple TV) with Home, Photos, Games and Settings.
struct RootView: View {
    private enum Tab: Hashable {
        case home, photos, games, settings
    }

    @State private var selection = Tab.home
    @State private var selectedSource: SlideshowSource?
    @State private var settings: AppSettings
    @State private var settingsLock = SettingsLock()
    @State private var speaker: Speaker
    @State private var catalog = PhotoCatalog()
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
            }
            SwiftUI.Tab(String(localized: FunMode.photos.title), systemImage: FunMode.photos.systemImage, value: Tab.photos) {
                PhotosHomeView(selectedSource: $selectedSource)
            }
            SwiftUI.Tab(String(localized: FunMode.games.title), systemImage: FunMode.games.systemImage, value: Tab.games) {
                GamesHomeView()
            }
            SwiftUI.Tab("Settings", systemImage: "gearshape", value: Tab.settings) {
                SettingsView()
            }
        }
        .environment(settings)
        .environment(settingsLock)
        .environment(speaker)
        .environment(catalog)
        .onOpenURL { url in
            guard let subject = DeepLink.subject(from: url) else { return }
            selection = .photos
            selectedSource = .subject(subject)
        }
        .onChange(of: scenePhase) {
            if scenePhase == .background { settingsLock.lock() }
        }
    }

    private func tab(for mode: FunMode) -> Tab {
        switch mode {
        case .photos: .photos
        case .games: .games
        }
    }
}

#Preview {
    RootView()
}

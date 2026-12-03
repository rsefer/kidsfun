import SwiftUI

/// Main navigation: a tab bar (Liquid Glass on iPhone and iPad, top bar on Apple TV) with Photos and Settings.
struct RootView: View {
    private enum Tab: Hashable {
        case photos, settings
    }

    @State private var selection = Tab.photos
    @State private var selectedSource: SlideshowSource?
    @State private var settings = AppSettings()
    @State private var settingsLock = SettingsLock()
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        TabView(selection: $selection) {
            SwiftUI.Tab(String(localized: FunMode.photos.title), systemImage: FunMode.photos.systemImage, value: Tab.photos) {
                PhotosHomeView(selectedSource: $selectedSource)
            }
            SwiftUI.Tab("Settings", systemImage: "gearshape", value: Tab.settings) {
                SettingsView()
            }
        }
        .environment(settings)
        .environment(settingsLock)
        .onOpenURL { url in
            guard let subject = DeepLink.subject(from: url) else { return }
            selection = .photos
            selectedSource = .subject(subject)
        }
        .onChange(of: scenePhase) {
            if scenePhase == .background { settingsLock.lock() }
        }
    }
}

#Preview {
    RootView()
}

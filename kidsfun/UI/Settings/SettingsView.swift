import SwiftUI

/// Settings tab. Shows a lock screen until the device owner authenticates.
struct SettingsView: View {
    @Environment(SettingsLock.self) private var lock

    var body: some View {
        NavigationStack {
            Group {
                if lock.isUnlocked {
                    SettingsForm()
                } else {
                    LockedView()
                }
            }
            .navigationTitle("Settings")
        }
        .task { await lock.unlock() }
        .onDisappear { lock.lock() }
    }
}

private struct LockedView: View {
    @Environment(SettingsLock.self) private var lock

    var body: some View {
        ContentUnavailableView {
            Label("Settings Locked", systemImage: "lock.fill")
        } description: {
            Text(lock.failureMessage ?? "Unlock with Face ID, Touch ID or your passcode.")
        } actions: {
            Button("Unlock") { Task { await lock.unlock() } }
                .buttonStyle(.borderedProminent)
        }
    }
}

private struct SettingsForm: View {
    @Environment(AppSettings.self) private var settings
    @State private var cacheSize: Int64?
    @State private var confirmsClear = false

    var body: some View {
        @Bindable var settings = settings
        Form {
            Section("Slideshow") {
                Picker("Time per Photo", selection: $settings.slideSeconds) {
                    ForEach(AppSettings.slideSecondsChoices, id: \.self) { seconds in
                        Text("\(seconds) seconds").tag(seconds)
                    }
                }
                Toggle("Show Captions", isOn: $settings.showsCaptions)
            }

            Section {
                Toggle("Parent Gate to Leave Games", isOn: $settings.requiresParentGate)
                Toggle("Speak Aloud", isOn: $settings.speaksAloud)
            } header: {
                Text("Games")
            } footer: {
                Text("The parent gate asks a grown-up question before a game can be closed.")
            }

            Section {
                ForEach(PhotoCategory.all) { category in
                    Toggle(category.title, isOn: Binding(
                        get: { settings.isVisible(category) },
                        set: { settings.setVisible(category, $0, among: PhotoCategory.all) }
                    ))
                }
            } header: {
                Text("Categories")
            } footer: {
                Text("Hidden categories don't appear on the Photos screen.")
            }

            Section("Storage") {
                LabeledContent("Saved Photos", value: cacheSize.map { $0.formatted(.byteCount(style: .file)) } ?? "…")
                Button("Clear Saved Photos", role: .destructive) { confirmsClear = true }
            }

            Section("About") {
                LabeledContent("Version", value: Bundle.main.versionDescription)
                Text("Photos and captions come from Wikipedia and Wikimedia Commons. Each photo's photographer is credited with it.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .task { cacheSize = await ImagePipeline.diskCacheSize() }
        .confirmationDialog("Clear all saved photos?", isPresented: $confirmsClear, titleVisibility: .visible) {
            Button("Clear Saved Photos", role: .destructive) {
                Task {
                    await ImagePipeline.clearCache()
                    cacheSize = await ImagePipeline.diskCacheSize()
                }
            }
        } message: {
            Text("Photos are downloaded again the next time they're needed.")
        }
    }
}

private extension Bundle {
    var versionDescription: String {
        let version = object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0"
        let build = object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "1"
        return "\(version) (\(build))"
    }
}

#Preview {
    SettingsView()
        .environment(SettingsLock())
        .environment(AppSettings())
}

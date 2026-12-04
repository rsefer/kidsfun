import SwiftUI

/// The app's top-level sections, shown as cards on the Home screen (Settings is for parents and isn't one). Add a case
/// here and a tab in `RootView` for each new section.
enum FunMode: String, CaseIterable, Identifiable {
    case photos
    case games
    case artwork

    var id: String { rawValue }

    var title: LocalizedStringResource {
        switch self {
        case .photos: "Photos"
        case .games: "Games"
        case .artwork: "Artwork"
        }
    }

    var systemImage: String {
        switch self {
        case .photos: "photo.on.rectangle.angled"
        case .games: "gamecontroller"
        case .artwork: "paintpalette"
        }
    }

    var tint: Color {
        switch self {
        case .photos: .teal
        case .games: .indigo
        case .artwork: .pink
        }
    }

    static let `default`: FunMode = .photos
}

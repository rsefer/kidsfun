import Foundation

/// The app's top-level modes. Photos is the default; add a case here (and in `RootView`) for each new mode.
enum FunMode: String, CaseIterable, Identifiable {
    case photos

    var id: String { rawValue }

    var title: LocalizedStringResource {
        switch self {
        case .photos: "Photos"
        }
    }

    var systemImage: String {
        switch self {
        case .photos: "photo.on.rectangle.angled"
        }
    }

    static let `default`: FunMode = .photos
}

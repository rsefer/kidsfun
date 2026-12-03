import SwiftUI

/// The games on the Games tab. Add a case, then fill in each switch below.
enum Game: CaseIterable, Identifiable {
    case sayTheName

    var id: String { String(describing: self) }

    var title: LocalizedStringResource {
        switch self {
        case .sayTheName: "Say the Name"
        }
    }

    var systemImage: String {
        switch self {
        case .sayTheName: "speaker.wave.2.fill"
        }
    }

    var tint: Color {
        switch self {
        case .sayTheName: .teal
        }
    }

    @MainActor @ViewBuilder
    func makeView() -> some View {
        switch self {
        case .sayTheName: SubjectGameHost { SayTheNameGame(subjects: $0) }
        }
    }
}

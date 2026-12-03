import SwiftUI

/// The games on the Games tab. Add a case, then fill in each switch below.
enum Game: CaseIterable, Identifiable {
    var id: String { String(describing: self) }

    var title: LocalizedStringResource {
        switch self {}
    }

    var systemImage: String {
        switch self {}
    }

    var tint: Color {
        switch self {}
    }
}

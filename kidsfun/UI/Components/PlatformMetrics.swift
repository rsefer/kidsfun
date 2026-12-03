import SwiftUI

/// Sizes that differ between handheld screens and the living-room TV.
enum PlatformMetrics {
    #if os(tvOS)
    static let gridMinimum: CGFloat = 360
    static let gridMaximum: CGFloat = 440
    static let gridSpacing: CGFloat = 48
    static let screenPadding: CGFloat = 60
    static let cardCornerRadius: CGFloat = 28
    static let sectionSpacing: CGFloat = 24
    static let sectionHeadingFont = Font.title
    static let slideshowInterval: Duration = .seconds(8)
    /// How much larger game content may grow than on a handheld, to suit a screen across the room.
    static let gameContentScale: CGFloat = 1.5
    #else
    static let gridMinimum: CGFloat = 150
    static let gridMaximum: CGFloat = 280
    static let gridSpacing: CGFloat = 16
    static let screenPadding: CGFloat = 16
    static let cardCornerRadius: CGFloat = 22
    static let sectionSpacing: CGFloat = 8
    static let sectionHeadingFont = Font.title2
    static let slideshowInterval: Duration = .seconds(6)
    static let gameContentScale: CGFloat = 1
    #endif
}

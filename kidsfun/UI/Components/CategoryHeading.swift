import SwiftUI

/// A section heading on the Photos home screen ("Animals", "Dinosaurs", ...) with a button to play the whole category.
struct CategoryHeading: View {
    let title: String
    /// The "Play All" action; headings without one (the Games tab) show just the title.
    var playAll: (() -> Void)?

    var body: some View {
        HStack {
            Text(title)
                .font(PlatformMetrics.sectionHeadingFont)
                .fontWeight(.bold)
                .fontDesign(.rounded)
                .accessibilityAddTraits(.isHeader)
            Spacer()
            if let playAll {
                Button("Play All", systemImage: "play.fill", action: playAll)
                    .labelStyle(.titleAndIcon)
                    #if os(tvOS)
                    .buttonStyle(.bordered)
                    #else
                    .buttonStyle(.glass)
                    #endif
                    .accessibilityLabel("Play all \(title)")
                    .accessibilityHint("Starts a slideshow mixing photos from every \(title) card")
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.top, PlatformMetrics.sectionSpacing)
    }
}

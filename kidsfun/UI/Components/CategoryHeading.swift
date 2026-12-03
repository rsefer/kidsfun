import SwiftUI

/// A section heading on the Photos home screen ("Animals", "Dinosaurs", ...).
struct CategoryHeading: View {
    let title: String

    var body: some View {
        Text(title)
            .font(PlatformMetrics.sectionHeadingFont)
            .bold()
            .fontDesign(.rounded)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.top, PlatformMetrics.sectionSpacing)
            .accessibilityAddTraits(.isHeader)
    }
}

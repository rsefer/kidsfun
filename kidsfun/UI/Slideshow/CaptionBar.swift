import SwiftUI

/// The headline (a fun fact if the subject has one, else the photo's caption) and photo credit pinned to the bottom of a slide, over a soft dark fade.
struct CaptionBar: View {
    let photo: SubjectPhoto

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            if photo.funFact != nil {
                Label("Fun fact", systemImage: "sparkles")
                    .font(creditFont.weight(.bold))
                    .textCase(.uppercase)
                    .foregroundStyle(.yellow)
            }
            Text(photo.headline)
                .font(captionFont)
                .fontWeight(.semibold)
                .lineLimit(4)
            if let credit = photo.credit {
                Text(credit)
                    .font(creditFont)
                    .foregroundStyle(.white.opacity(0.75))
                    .lineLimit(1)
            }
        }
        .foregroundStyle(.white)
        .shadow(radius: 3)
        .padding(.horizontal, PlatformMetrics.screenPadding)
        .padding(.top, 48)
        .padding(.bottom, PlatformMetrics.screenPadding)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.linearGradient(colors: [.clear, .black.opacity(0.8)], startPoint: .top, endPoint: .bottom))
        .accessibilityElement(children: .combine)
    }

    #if os(tvOS)
    private var captionFont: Font { .title2 }
    private var creditFont: Font { .callout }
    #else
    private var captionFont: Font { .title3 }
    private var creditFont: Font { .caption }
    #endif
}

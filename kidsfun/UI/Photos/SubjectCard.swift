import Kingfisher
import SwiftUI

/// A tappable card: the subject's lead Wikipedia photo with its name along the bottom.
struct SubjectCard: View {
    let subject: Subject
    let imageURL: URL?
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Color.clear
                .aspectRatio(4 / 3, contentMode: .fit)
                .overlay { photo }
                .overlay(alignment: .bottomLeading) { nameplate }
                .clipShape(.rect(cornerRadius: PlatformMetrics.cardCornerRadius))
        }
        .cardButtonStyle()
        .accessibilityLabel(subject.name)
        .accessibilityHint("Starts a photo slideshow")
    }

    @ViewBuilder
    private var photo: some View {
        if let imageURL {
            KFImage(imageURL)
                .placeholder { PhotoPlaceholder() }
                .fade(duration: 0.25)
                .cancelOnDisappear(true)
                .resizable()
                .scaledToFill()
        } else {
            PhotoPlaceholder()
        }
    }

    private var nameplate: some View {
        Text(subject.name)
            .font(.title2)
            .bold()
            .fontDesign(.rounded)
            .foregroundStyle(.white)
            .shadow(radius: 4)
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            .padding(.horizontal, 14)
            .padding(.top, 36)
            .padding(.bottom, 12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(.linearGradient(colors: [.clear, .black.opacity(0.7)], startPoint: .top, endPoint: .bottom))
    }
}

struct PhotoPlaceholder: View {
    var body: some View {
        ZStack {
            Rectangle().fill(.quaternary)
            Image(systemName: "pawprint.fill")
                .font(.largeTitle)
                .foregroundStyle(.secondary)
        }
        .accessibilityHidden(true)
    }
}

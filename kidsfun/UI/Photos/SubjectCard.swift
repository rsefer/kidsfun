import Kingfisher
import SwiftUI

/// A tappable card: the subject's lead Wikipedia photo with its name along the bottom.
struct SubjectCard: View {
    let subject: Subject
    let imageURL: URL?
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 0) {
                Color.clear
                    .aspectRatio(4 / 3, contentMode: .fit)
                    .overlay { photo }
                    .clipped()
                nameplate
            }
            .cardSurface()
            .clipShape(.rect(cornerRadius: PlatformMetrics.cardCornerRadius, style: .continuous))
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
        let crayon = Theme.crayon(for: subject.name)
        return HStack(spacing: 8) {
            Circle().fill(crayon.gradient).frame(width: 14, height: 14)
            Text(subject.name)
                .font(.headline.weight(.bold))
                .fontDesign(.rounded)
                .foregroundStyle(.primary)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 11)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(crayon.opacity(0.2))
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

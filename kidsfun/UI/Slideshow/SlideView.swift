import Kingfisher
import OSLog
import SwiftUI

/// One slide: the photo, scaled to fit, with its caption at the bottom.
struct SlideView: View {
    let photo: SubjectPhoto
    @Environment(AppSettings.self) private var settings
    @State private var loadFailed = false
    @State private var attempt = 0

    private static let logger = Logger(subsystem: Bundle.main.bundleIdentifier ?? "KidsFun", category: "slides")

    var body: some View {
        ZStack(alignment: .bottom) {
            KFImage(photo.imageURL)
                .placeholder { ProgressView().controlSize(.large).tint(.white) }
                .retry(maxCount: 3, interval: .seconds(2))
                .onSuccess { _ in loadFailed = false }
                .onFailure { error in
                    Self.logger.error("Failed to load \(photo.imageURL, privacy: .public): \(error.localizedDescription, privacy: .public)")
                    loadFailed = true
                }
                .fade(duration: 0.3)
                .resizable()
                .scaledToFit()
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .id(attempt)
                .accessibilityLabel(photo.caption)
                .accessibilityAddTraits(.isImage)
            if loadFailed {
                retryButton
            }
            if settings.showsCaptions {
                CaptionBar(photo: photo)
            }
        }
    }

    private var retryButton: some View {
        Button("Photo didn't load. Try Again", systemImage: "arrow.clockwise") {
            loadFailed = false
            attempt += 1
        }
        .frame(maxHeight: .infinity)
    }
}

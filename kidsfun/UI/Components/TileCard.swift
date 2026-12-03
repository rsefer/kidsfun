import SwiftUI

/// A big, friendly colored tile with a symbol and a title. Every tile is the same size, whatever its title.
struct TileCard: View {
    enum Prominence {
        case standard
        case large

        var scale: CGFloat {
            self == .large ? 1.5 : 1
        }
    }

    let title: LocalizedStringResource
    let systemImage: String
    let tint: Color
    var prominence = Prominence.standard
    let action: () -> Void

    #if os(tvOS)
    private let symbolSize: CGFloat = 64
    private let titleSize: CGFloat = 38
    #else
    private let symbolSize: CGFloat = 40
    private let titleSize: CGFloat = 21
    #endif

    var body: some View {
        Button(action: action) {
            // Size the tile first, then lay the content over it, so every tile is exactly the same size.
            Color.clear
                .aspectRatio(4 / 3, contentMode: .fit)
                .overlay {
                    VStack(spacing: 8 * prominence.scale) {
                        Image(systemName: systemImage)
                            .font(.system(size: symbolSize * prominence.scale))
                            .symbolRenderingMode(.hierarchical)
                            .frame(height: symbolSize * prominence.scale * 1.2)
                        Text(title)
                            .font(.system(size: titleSize * prominence.scale, weight: .bold, design: .rounded))
                            .minimumScaleFactor(0.6)
                            .lineLimit(2)
                            .multilineTextAlignment(.center)
                    }
                    .foregroundStyle(.white)
                    .padding(.horizontal, 12)
                }
                .background(tint.gradient, in: .rect(cornerRadius: PlatformMetrics.cardCornerRadius))
        }
        .cardButtonStyle()
        .accessibilityLabel(Text(title))
    }
}

import Kingfisher
import SwiftUI

/// A Home screen card: a mosaic previewing a section over its title, on the section's color. Every card is the same size.
struct HomeCard<Mosaic: View>: View {
    let title: LocalizedStringResource
    let tint: Color
    let action: () -> Void
    @ViewBuilder let mosaic: Mosaic

    #if os(tvOS)
    private let titleSize: CGFloat = 40
    private let inset: CGFloat = 22
    #else
    private let titleSize: CGFloat = 26
    private let inset: CGFloat = 14
    #endif

    var body: some View {
        Button(action: action) {
            // Size the card first, then lay the content over it, so every card is exactly the same size.
            Color.clear
                .aspectRatio(4 / 3, contentMode: .fit)
                .overlay {
                    VStack(spacing: inset * 0.7) {
                        mosaic
                            .accessibilityHidden(true)
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                        HStack(spacing: inset * 0.6) {
                            Text(title)
                                .font(.system(size: titleSize, weight: .bold, design: .rounded))
                                .foregroundStyle(.white)
                                .lineLimit(1)
                                .minimumScaleFactor(0.6)
                            Spacer(minLength: 0)
                            Image(systemName: "chevron.right")
                                .font(.system(size: titleSize * 0.6, weight: .bold))
                                .foregroundStyle(.white)
                                .frame(width: titleSize * 1.3, height: titleSize * 1.3)
                                .background(.white.opacity(0.22), in: .circle)
                        }
                    }
                    .padding(inset)
                }
                .funTile(tint: tint)
        }
        .cardButtonStyle()
        .accessibilityLabel(Text(title))
    }
}

/// A grid that fills the space it's given, `columns` across, with every cell the same size.
private struct MosaicGrid<Item: Hashable, Cell: View>: View {
    let items: [Item]
    let columns: Int
    let spacing: CGFloat
    @ViewBuilder let cell: (Item) -> Cell

    var body: some View {
        let rows = stride(from: 0, to: items.count, by: columns).map { Array(items[$0..<min($0 + columns, items.count)]) }
        VStack(spacing: spacing) {
            ForEach(rows.indices, id: \.self) { row in
                HStack(spacing: spacing) {
                    ForEach(rows[row], id: \.self) { item in
                        cell(item)
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                    }
                }
            }
        }
    }
}

/// One photo from each category, as a grid of the same cards the Photos tab shows.
struct PhotoMosaic: View {
    @Environment(PhotoCatalog.self) private var catalog

    var body: some View {
        MosaicGrid(items: catalog.categoryCoverImages, columns: 3, spacing: 6) { url in
            KFImage(url)
                .fade(duration: 0.25)
                .resizable()
                .scaledToFill()
                .frame(minWidth: 0, minHeight: 0)
                .background(.white.opacity(0.2))
                .clipShape(.rect(cornerRadius: 8, style: .continuous))
        }
        .overlay {
            if catalog.categoryCoverImages.isEmpty {
                Image(systemName: FunMode.photos.systemImage)
                    .font(.largeTitle)
                    .foregroundStyle(.white.opacity(0.8))
            }
        }
    }
}

/// Every game's icon, as a grid of small tiles.
struct GameIconMosaic: View {
    var body: some View {
        MosaicGrid(items: Game.allCases, columns: 4, spacing: 6) { game in
            GeometryReader { proxy in
                RoundedRectangle(cornerRadius: 10)
                    .fill(.white.opacity(0.22))
                    .overlay {
                        Image(systemName: game.systemImage)
                            .resizable()
                            .scaledToFit()
                            .symbolRenderingMode(.hierarchical)
                            .foregroundStyle(.white)
                            .padding(min(proxy.size.width, proxy.size.height) * 0.22)
                    }
            }
        }
    }
}

/// A handful of stickers, as a grid of small tiles.
struct StickerMosaic: View {
    private let emoji = ["🦁", "🚀", "🌈", "🐠", "🦖", "🍦", "🎈", "🐘"]

    var body: some View {
        MosaicGrid(items: emoji, columns: 4, spacing: 6) { sticker in
            GeometryReader { proxy in
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(.white.opacity(0.28))
                    .overlay {
                        Text(sticker).font(.system(size: min(proxy.size.width, proxy.size.height) * 0.6))
                    }
            }
        }
    }
}

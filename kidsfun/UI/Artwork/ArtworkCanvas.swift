import SwiftUI

/// The shape every picture has, so the same stickers land in the same places on a phone and on a TV.
nonisolated enum ArtworkLayout {
    static let aspectRatio: CGFloat = 4 / 3

    /// A sticker at standard size is this wide, in a picture `width` wide.
    static func stickerSide(inWidth width: CGFloat) -> CGFloat {
        width * 0.13
    }
}

/// A finished picture, read-only: the background with its stickers on top. Used for the gallery's thumbnails.
struct ArtworkCanvas: View {
    let artwork: Artwork

    var body: some View {
        ZStack {
            ArtworkBackgroundView(background: artwork.background)
            GeometryReader { proxy in
                ForEach(artwork.placements) { placement in
                    StickerGlyph(placement: placement, canvasWidth: proxy.size.width)
                        .position(x: placement.x * proxy.size.width, y: placement.y * proxy.size.height)
                }
            }
        }
        .aspectRatio(ArtworkLayout.aspectRatio, contentMode: .fit)
        .clipped()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Artwork on a \(artwork.background.title.lowercased()) background, \(artwork.placements.count) stickers")
    }
}

/// One sticker's picture at its size and tilt.
struct StickerGlyph: View {
    let placement: StickerPlacement
    let canvasWidth: CGFloat

    var body: some View {
        let side = ArtworkLayout.stickerSide(inWidth: canvasWidth) * placement.scale
        Text(placement.stickerID)
            .font(.system(size: side * 0.82))
            .frame(width: side, height: side)
            .rotationEffect(.degrees(placement.rotation))
            .accessibilityHidden(true)
    }
}

/// What a picture is drawn on, painted from plain shapes so no image files are needed.
struct ArtworkBackgroundView: View {
    let background: ArtworkBackground

    var body: some View {
        GeometryReader { proxy in
            let size = proxy.size
            ZStack {
                switch background {
                case .blank: blank
                case .sky: sky(size)
                case .meadow: meadow(size)
                case .ocean: ocean(size)
                case .space: space(size)
                case .sunset: sunset(size)
                }
            }
            .frame(width: size.width, height: size.height)
        }
        .accessibilityHidden(true)
    }

    private var blank: some View {
        Color.white
    }

    private func cloud(at x: CGFloat, _ y: CGFloat, size: CGSize, scale: CGFloat = 1) -> some View {
        let unit = size.width * 0.09 * scale
        return ZStack {
            Capsule().frame(width: unit * 3, height: unit * 1.1).offset(y: unit * 0.3)
            Circle().frame(width: unit * 1.5).offset(x: -unit * 0.5, y: -unit * 0.1)
            Circle().frame(width: unit * 1.2).offset(x: unit * 0.5, y: -unit * 0.05)
        }
        .foregroundStyle(.white.opacity(0.92))
        .position(x: x * size.width, y: y * size.height)
    }

    private func sky(_ size: CGSize) -> some View {
        ZStack {
            LinearGradient(colors: [Color(red: 0.42, green: 0.74, blue: 0.98), Color(red: 0.80, green: 0.93, blue: 1)], startPoint: .top, endPoint: .bottom)
            Circle().fill(Color(red: 1, green: 0.88, blue: 0.3)).frame(width: size.width * 0.16)
                .position(x: size.width * 0.82, y: size.height * 0.2)
            cloud(at: 0.2, 0.25, size: size)
            cloud(at: 0.55, 0.52, size: size, scale: 0.8)
            cloud(at: 0.85, 0.7, size: size, scale: 0.9)
        }
    }

    private func meadow(_ size: CGSize) -> some View {
        ZStack {
            LinearGradient(colors: [Color(red: 0.55, green: 0.80, blue: 0.99), Color(red: 0.85, green: 0.95, blue: 1)], startPoint: .top, endPoint: .bottom)
            Circle().fill(Color(red: 1, green: 0.88, blue: 0.3)).frame(width: size.width * 0.14)
                .position(x: size.width * 0.15, y: size.height * 0.18)
            cloud(at: 0.6, 0.2, size: size, scale: 0.9)
            Ellipse().fill(Color(red: 0.45, green: 0.77, blue: 0.4)).frame(width: size.width * 1.3, height: size.height * 0.6)
                .position(x: size.width * 0.25, y: size.height * 0.92)
            Ellipse().fill(Color(red: 0.33, green: 0.68, blue: 0.35)).frame(width: size.width * 1.4, height: size.height * 0.55)
                .position(x: size.width * 0.85, y: size.height * 1.0)
        }
    }

    private func ocean(_ size: CGSize) -> some View {
        ZStack {
            LinearGradient(colors: [Color(red: 0.45, green: 0.86, blue: 0.95), Color(red: 0.10, green: 0.42, blue: 0.80)], startPoint: .top, endPoint: .bottom)
            ForEach(0..<4, id: \.self) { row in
                Capsule().fill(.white.opacity(0.18)).frame(width: size.width * (0.5 + 0.1 * CGFloat(row % 2)), height: size.height * 0.025)
                    .position(x: size.width * (row.isMultiple(of: 2) ? 0.3 : 0.72), y: size.height * (0.2 + 0.18 * CGFloat(row)))
            }
            Ellipse().fill(Color(red: 0.96, green: 0.87, blue: 0.62)).frame(width: size.width * 1.4, height: size.height * 0.3)
                .position(x: size.width * 0.5, y: size.height * 1.02)
        }
    }

    private func space(_ size: CGSize) -> some View {
        ZStack {
            LinearGradient(colors: [Color(red: 0.05, green: 0.05, blue: 0.2), Color(red: 0.22, green: 0.10, blue: 0.40)], startPoint: .top, endPoint: .bottom)
            Canvas { context, canvasSize in
                for index in 0..<70 {
                    let seed = Double(index)
                    let x = (sin(seed * 12.9898) * 43758.5453).truncatingRemainder(dividingBy: 1)
                    let y = (sin(seed * 78.233) * 12345.6789).truncatingRemainder(dividingBy: 1)
                    let radius = 1 + abs(sin(seed * 3.1)) * 2.2
                    let dot = Path(ellipseIn: CGRect(x: abs(x) * canvasSize.width, y: abs(y) * canvasSize.height, width: radius * 2, height: radius * 2))
                    context.fill(dot, with: .color(.white.opacity(0.5 + abs(sin(seed)) * 0.5)))
                }
            }
        }
    }

    private func sunset(_ size: CGSize) -> some View {
        ZStack {
            LinearGradient(
                colors: [Color(red: 0.40, green: 0.30, blue: 0.75), Color(red: 0.96, green: 0.45, blue: 0.55), Color(red: 1, green: 0.78, blue: 0.40)],
                startPoint: .top,
                endPoint: .bottom
            )
            Circle().fill(Color(red: 1, green: 0.93, blue: 0.6)).frame(width: size.width * 0.28)
                .position(x: size.width * 0.5, y: size.height * 0.72)
            Ellipse().fill(Color(red: 0.25, green: 0.17, blue: 0.4)).frame(width: size.width * 1.3, height: size.height * 0.5)
                .position(x: size.width * 0.2, y: size.height * 1.0)
            Ellipse().fill(Color(red: 0.19, green: 0.12, blue: 0.33)).frame(width: size.width * 1.2, height: size.height * 0.42)
                .position(x: size.width * 0.9, y: size.height * 1.02)
        }
    }
}

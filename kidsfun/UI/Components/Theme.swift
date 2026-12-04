import SwiftUI
import UIKit

/// The app's look: a calm, precise canvas in the spirit of Linear (quiet neutrals, hairline borders, soft shadows),
/// with crayon-bright accents so it still feels like a classroom.
enum Theme {
    /// The page behind everything fades from a pale sky to warm cream (deep blue to indigo in dark mode).
    static let skyTop = Color(light: (0.88, 0.94, 1.0), dark: (0.07, 0.09, 0.17))
    static let skyBottom = Color(light: (1.0, 0.97, 0.89), dark: (0.11, 0.09, 0.17))
    /// Cards and panels sitting on the canvas.
    static let surface = Color(light: (1, 1, 1), dark: (0.115, 0.12, 0.138))
    /// Hairlines around cards.
    static let border = Color(light: (0.07, 0.08, 0.12, 0.10), dark: (1, 1, 1, 0.10))
    /// The main interactive color (tab bar, links).
    static let accent = Color(light: (0.30, 0.38, 0.95), dark: (0.50, 0.58, 1))
    /// The friendly "go on" color of the Next arrow.
    static let go = Color(light: (0.18, 0.70, 0.45), dark: (0.25, 0.78, 0.52))

    /// Classroom crayon colors, bright but not harsh.
    static let crayons: [Color] = [
        Color(light: (0.93, 0.34, 0.34), dark: (0.96, 0.45, 0.45)),  // red
        Color(light: (0.96, 0.60, 0.20), dark: (0.98, 0.68, 0.34)),  // orange
        Color(light: (0.96, 0.78, 0.16), dark: (0.98, 0.84, 0.32)),  // yellow
        Color(light: (0.22, 0.72, 0.48), dark: (0.32, 0.80, 0.56)),  // green
        Color(light: (0.18, 0.72, 0.74), dark: (0.30, 0.80, 0.80)),  // teal
        Color(light: (0.30, 0.55, 0.96), dark: (0.45, 0.65, 0.98)),  // blue
        Color(light: (0.56, 0.42, 0.93), dark: (0.66, 0.54, 0.96)),  // purple
        Color(light: (0.95, 0.46, 0.68), dark: (0.97, 0.58, 0.77)),  // pink
    ]

    /// A crayon color that is always the same for the same text, so a card keeps its color between launches.
    static func crayon(for text: String) -> Color {
        let sum = text.unicodeScalars.reduce(0) { ($0 &* 31 &+ Int($1.value)) & 0xFFFF }
        return crayons[sum % crayons.count]
    }
}

extension Color {
    /// A color that adapts to light and dark mode, given as (red, green, blue[, alpha]) tuples.
    fileprivate nonisolated init(light: (Double, Double, Double), dark: (Double, Double, Double)) {
        self.init(light: (light.0, light.1, light.2, 1), dark: (dark.0, dark.1, dark.2, 1))
    }

    /// UIKit resolves dynamic colors on whatever thread is rendering, so this must not be main-actor isolated.
    fileprivate nonisolated init(light: (Double, Double, Double, Double), dark: (Double, Double, Double, Double)) {
        self.init(uiColor: UIColor { @Sendable traits in
            let value = traits.userInterfaceStyle == .dark ? dark : light
            return UIColor(red: value.0, green: value.1, blue: value.2, alpha: value.3)
        })
    }
}

/// The page background: a soft sky-to-cream wash with faint, scattered doodles (stars, hearts, clouds, pencils) in
/// crayon colors, like the margins of a kindergarten worksheet. Quiet enough to ignore, playful enough to notice.
struct AppBackground: View {
    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Theme.skyTop, Theme.skyBottom],
                startPoint: .top,
                endPoint: .bottom
            )
            Doodles()
        }
        .ignoresSafeArea()
        .accessibilityHidden(true)
    }
}

private struct Doodles: View {
    private static let symbols = [
        "star.fill", "heart.fill", "cloud.fill", "pencil", "sparkle", "moon.fill", "leaf.fill", "drop.fill",
        "circle.fill", "triangle.fill", "square.fill", "scribble", "sun.max.fill", "paintbrush.pointed.fill",
    ]
    private let cell: CGFloat = 110

    var body: some View {
        Canvas { context, size in
            let resolved = Self.symbols.map { context.resolve(Image(systemName: $0)) }
            let columns = Int(size.width / cell) + 2
            let rows = Int(size.height / cell) + 2
            for row in 0..<rows {
                for column in 0..<columns {
                    // A fixed pseudo-random roll per cell, so the pattern is the same every time it's drawn.
                    let roll = Self.roll(row, column)
                    guard roll % 5 != 0 else { continue }
                    var image = resolved[roll % resolved.count]
                    image.shading = .color(Theme.crayons[(roll / 7) % Theme.crayons.count].opacity(0.16))
                    let side = CGFloat(18 + (roll / 3) % 16)
                    let x = (CGFloat(column) + 0.2 + CGFloat((roll / 11) % 60) / 100) * cell
                    let y = (CGFloat(row) + 0.2 + CGFloat((roll / 13) % 60) / 100) * cell
                    var rotated = context
                    rotated.translateBy(x: x, y: y)
                    rotated.rotate(by: .degrees(Double((roll / 17) % 70) - 35))
                    rotated.draw(image, in: CGRect(x: -side / 2, y: -side / 2, width: side, height: side))
                }
            }
        }
        .allowsHitTesting(false)
    }

    private static func roll(_ row: Int, _ column: Int) -> Int {
        var value = UInt32(truncatingIfNeeded: row &* 73_856_093 ^ column &* 19_349_663 ^ 83_492_791)
        value = (value ^ (value >> 13)) &* 1_274_126_177
        return Int((value ^ (value >> 16)) & 0x7FFF_FFFF)
    }
}

extension View {
    /// The page background for a screen's scrolling content.
    func appBackground() -> some View {
        background { AppBackground() }
    }

    /// A card: surface color, hairline border and a soft shadow.
    func cardSurface(cornerRadius: CGFloat = PlatformMetrics.cardCornerRadius) -> some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        return background {
            shape.fill(Theme.surface)
                .overlay { shape.strokeBorder(Theme.border, lineWidth: 1) }
                .shadow(color: .black.opacity(0.07), radius: 10, y: 4)
        }
    }
}

extension View {
    /// A big saturated tile: the color's gradient, a glossy edge and a soft glow shadow.
    func funTile(tint: Color, cornerRadius: CGFloat = PlatformMetrics.cardCornerRadius) -> some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        return background {
            ZStack {
                shape.fill(tint.gradient)
                shape.strokeBorder(.white.opacity(0.3), lineWidth: 1.5)
            }
            .shadow(color: tint.opacity(0.35), radius: 10, y: 5)
        }
    }
}

/// A white symbol in a soft, translucent bubble: the icon of a game or section on its colored tile.
struct IconBubble: View {
    let systemImage: String
    var size: CGFloat = 64

    var body: some View {
        Image(systemName: systemImage)
            .font(.system(size: size * 0.5, weight: .semibold))
            .symbolRenderingMode(.hierarchical)
            .foregroundStyle(.white)
            .frame(width: size, height: size)
            .background(.white.opacity(0.22), in: .circle)
            .accessibilityHidden(true)
    }
}

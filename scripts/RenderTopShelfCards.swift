// Draws the Apple TV Top Shelf's game cards into TopShelf/ (card-<game id>.png). Run with `make topshelf-cards`
// after adding or restyling a game.
import AppKit
import SwiftUI

private struct GameCard: View {
    let game: Game

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [game.tint.opacity(0.45), game.tint.opacity(0.2)], startPoint: .topLeading, endPoint: .bottomTrailing
            )
            Image(systemName: game.systemImage)
                .font(.system(size: 170, weight: .semibold))
                .foregroundStyle(.white)
                .shadow(color: game.tint.opacity(0.5), radius: 12, y: 6)
        }
        .frame(width: 608, height: 342)
    }
}

@main
struct RenderTopShelfCards {
    @MainActor
    static func main() throws {
        let directory = URL(fileURLWithPath: CommandLine.arguments[1], isDirectory: true)
        for game in Game.allCases {
            let renderer = ImageRenderer(content: GameCard(game: game))
            renderer.scale = 2
            guard let image = renderer.cgImage, let data = NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:]) else {
                fatalError("Couldn't render \(game.id)")
            }
            try data.write(to: directory.appending(path: "card-\(game.id).png"))
        }
    }
}

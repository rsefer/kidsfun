import CoreGraphics
import Foundation

/// What a picture is drawn on. `blank` is plain paper; the rest are simple scenes drawn in code.
nonisolated enum ArtworkBackground: String, CaseIterable, Identifiable, Codable, Sendable {
    case blank, sky, meadow, ocean, space, sunset

    var id: String { rawValue }

    var title: String {
        switch self {
        case .blank: "Blank"
        case .sky: "Sky"
        case .meadow: "Meadow"
        case .ocean: "Ocean"
        case .space: "Space"
        case .sunset: "Sunset"
        }
    }
}

/// One sticker stuck on a picture. The position is a fraction of the picture's width and height (0 to 1), so a picture
/// looks the same on a phone and on a TV.
nonisolated struct StickerPlacement: Codable, Hashable, Identifiable, Sendable {
    var id = UUID()
    let stickerID: String
    var x: Double
    var y: Double
    /// 1 is the standard size.
    var scale: Double = 1
    /// Degrees, clockwise.
    var rotation: Double = 0

    static let scaleRange = 0.4...3.5
}

/// A picture the child made: a background and as many stickers as they like.
nonisolated struct Artwork: Codable, Hashable, Identifiable, Sendable {
    /// A very busy picture is still fine, but there is a ceiling so saved data stays small.
    static let maximumStickers = 250

    var id = UUID()
    var background: ArtworkBackground
    /// Back to front: later stickers sit on top.
    var placements: [StickerPlacement] = []
    var createdAt = Date()
    var modifiedAt = Date()

    /// Sticks a sticker on, near the middle unless told where. Returns the new placement's id, or nil if the picture is full.
    @discardableResult
    mutating func add(_ sticker: Sticker, x: Double = 0.5, y: Double = 0.5, jitter: Double = 0.06) -> StickerPlacement.ID? {
        guard placements.count < Self.maximumStickers else { return nil }
        let placement = StickerPlacement(
            stickerID: sticker.id,
            x: min(max(x + Double.random(in: -jitter...jitter), 0.04), 0.96),
            y: min(max(y + Double.random(in: -jitter...jitter), 0.04), 0.96)
        )
        placements.append(placement)
        touch()
        return placement.id
    }

    mutating func move(_ id: StickerPlacement.ID, toX x: Double, y: Double) {
        update(id) {
            $0.x = min(max(x, 0), 1)
            $0.y = min(max(y, 0), 1)
        }
    }

    mutating func nudge(_ id: StickerPlacement.ID, dx: Double, dy: Double) {
        guard let placement = placements.first(where: { $0.id == id }) else { return }
        move(id, toX: placement.x + dx, y: placement.y + dy)
    }

    mutating func scale(_ id: StickerPlacement.ID, by factor: Double) {
        update(id) { $0.scale = min(max($0.scale * factor, StickerPlacement.scaleRange.lowerBound), StickerPlacement.scaleRange.upperBound) }
    }

    mutating func rotate(_ id: StickerPlacement.ID, by degrees: Double) {
        update(id) {
            let turned = ($0.rotation + degrees).truncatingRemainder(dividingBy: 360)
            $0.rotation = turned < 0 ? turned + 360 : turned
        }
    }

    mutating func remove(_ id: StickerPlacement.ID) {
        placements.removeAll { $0.id == id }
        touch()
    }

    mutating func bringToFront(_ id: StickerPlacement.ID) {
        guard let index = placements.firstIndex(where: { $0.id == id }), index != placements.count - 1 else { return }
        placements.append(placements.remove(at: index))
        touch()
    }

    mutating func removeAll() {
        placements.removeAll()
        touch()
    }

    private mutating func update(_ id: StickerPlacement.ID, _ change: (inout StickerPlacement) -> Void) {
        guard let index = placements.firstIndex(where: { $0.id == id }) else { return }
        change(&placements[index])
        touch()
    }

    private mutating func touch() {
        modifiedAt = Date()
    }
}

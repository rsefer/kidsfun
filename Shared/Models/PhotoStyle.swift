import Foundation

/// What kind of images count as good slides for a subject, since Wikipedia's image lists mix
/// photographs with maps, diagrams, scans and artwork.
nonisolated enum PhotoStyle: Hashable, Sendable {
    /// Living things: JPEG photographs only.
    case photographs
    /// Extinct things have no live photos. Restoration art and photos of models are the pictures, so artwork
    /// is welcome and PNG is allowed.
    case paleoart

    var allowedFileExtensions: [String] {
        switch self {
        case .photographs: [".jpg", ".jpeg"]
        case .paleoart: [".jpg", ".jpeg", ".png"]
        }
    }

    var allowedMIMETypes: Set<String> {
        switch self {
        case .photographs: ["image/jpeg"]
        case .paleoart: ["image/jpeg", "image/png"]
        }
    }

    /// Words in a Commons file name that mark things that make poor slides.
    private var blockedNameFragments: [String] {
        let shared = [
            "map", "range", "distribution", "distibución", "diagram", "chart", "graph", "cladogram", "phylogen",
            "taxonomy", "logo", "icon", "flag", "symbol", "silhouette", "status", "commons", "wiki", "stamp",
            "coin", "poster", "army", "enlist", "lithograph", "cartoon", "timeline",
        ]
        switch self {
        case .photographs:
            return shared + [
                "skeleton", "skull", "fossil", "evolution", "illustration", "drawing", "engraving", "painting",
                "plate", "sketch", "relief", "sculpture", "statue", "mosaic", "carving", "tapestry", "manuscript",
                "medieval", "assyrian", "ashurbanipal", "heraldry", "emblem", "coat of arms", "bronze", "mural", "fresco",
            ]
        case .paleoart:
            // Line-art skeletal diagrams, size charts and close-ups of single bones are dull slides.
            return shared + [
                "skeletal", "scale", "size", "evolution", "tooth", "teeth", "vertebra", "bone", "femur", "humerus",
                "claw", "coprolite", "trackway", "footprint", "quarry", "scapul", "tibia", "spiral", "geological",
                "definition", " bw",
            ]
        }
    }

    func accepts(fileTitle: String) -> Bool {
        let name = fileTitle.lowercased()
        guard allowedFileExtensions.contains(where: name.hasSuffix) else { return false }
        guard !blockedNameFragments.contains(where: name.contains) else { return false }
        // Scans of old books and prints carry their publication year (e.g. "(1896)").
        return name.firstMatch(of: /\b(1[5-8]\d\d|19[0-4]\d)\b/) == nil
    }

    func accepts(mimeType: String?) -> Bool {
        mimeType.map(allowedMIMETypes.contains) ?? false
    }
}

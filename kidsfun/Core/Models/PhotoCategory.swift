import Foundation

/// A headed group of subjects on the Photos home screen.
nonisolated struct PhotoCategory: Identifiable, Hashable, Sendable {
    let title: String
    /// Alphabetical by name.
    let subjects: [Subject]

    init(title: String, subjects: [Subject]) {
        self.title = title
        self.subjects = subjects.sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }

    var id: String { title }

    /// This category narrowed to what a search query matches, or nil if nothing does. A query that matches the
    /// category's own title ("dino") keeps every subject; a blank query keeps everything.
    func filtered(by query: String) -> PhotoCategory? {
        let query = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty, !title.localizedStandardContains(query) else { return self }
        let matches = subjects.filter { $0.matches(query) }
        return matches.isEmpty ? nil : PhotoCategory(title: title, subjects: matches)
    }

    static let animals = PhotoCategory(title: "Animals", subjects: [
        Subject(name: "Gorilla", articles: ["Gorilla", "Mountain gorilla", "Western gorilla"], keywords: ["gorilla", "silverback"]),
        Subject(name: "Lion", articles: ["Lion", "Asiatic lion"], keywords: ["lion", "panthera leo"]),
        Subject(name: "Tiger", articles: ["Tiger", "Bengal tiger", "Siberian tiger"]),
        Subject(name: "Hippo", articles: ["Hippopotamus"]),
        Subject(name: "Rhino", articles: ["Rhinoceros", "White rhinoceros", "Black rhinoceros"]),
        Subject(name: "Elephant", articles: ["Elephant", "African bush elephant", "Asian elephant"]),
        Subject(name: "Giraffe", articles: ["Giraffe"]),
        Subject(name: "Zebra", articles: ["Zebra", "Plains zebra"]),
        Subject(name: "Cheetah", articles: ["Cheetah"]),
        Subject(name: "Panda", articles: ["Giant panda"]),
        Subject(name: "Polar Bear", articles: ["Polar bear"], keywords: ["polar bear", "ursus maritimus"]),
        Subject(name: "Penguin", articles: ["Penguin", "Emperor penguin"], keywords: ["penguin", "aptenodytes", "pygoscelis", "spheniscus"]),
    ])

    /// Dinosaurs are pictured by Commons' curated "life restorations" (artwork) and "models" (photos of life-size
    /// models) categories; the card leads with a hand-picked restoration.
    static let dinosaurs = PhotoCategory(title: "Dinosaurs", subjects: [
        dinosaur("T. rex", article: "Tyrannosaurus", leadFile: "Trexg.jpg"),
        dinosaur("Triceratops", leadFile: "Triceratops & Torosaurus.jpg"),
        dinosaur("Stegosaurus", leadFile: "Stegosaurus species.jpg"),
        dinosaur("Velociraptor", leadFile: "Fred Wierum Velociraptor.png"),
        dinosaur("Brachiosaurus", leadFile: "Brachiosaurus altithorax side profile.png"),
        dinosaur("Ankylosaurus", leadFile: "Ankylosaurus 2026.jpg"),
        dinosaur("Spinosaurus", leadFile: "Spinosaurus Model (2).png"),
        dinosaur("Diplodocus", leadFile: "Diplodocus carnegii (flipped, cropped).jpg"),
        dinosaur("Parasaurolophus", leadFile: "Parasaurolophus walkeri.png"),
        dinosaur("Allosaurus", leadFile: "202009 Allosaurus fragilis.png"),
    ])

    /// Every category, in display order.
    static let all = [animals, dinosaurs]

    /// The genus name is the article title and the Commons category prefix.
    private static func dinosaur(_ name: String, article: String? = nil, leadFile: String) -> Subject {
        let genus = article ?? name
        return Subject(
            name: name,
            articles: [genus],
            style: .paleoart,
            commonsCategories: ["\(genus) life restorations", "\(genus) models"],
            leadFile: "File:\(leadFile)"
        )
    }
}

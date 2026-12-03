import Foundation

nonisolated struct Animal: Identifiable, Hashable, Sendable {
    let name: String
    /// Wikipedia article titles. The first supplies the card's lead photo; all of them feed the slideshow.
    let articles: [String]
    /// Lowercased words a photo's file name or description must contain to count as showing this animal.
    /// Wikipedia articles also carry fossils, relatives and diagrams; this keeps the slideshow on topic.
    let keywords: [String]

    init(name: String, articles: [String], keywords: [String]? = nil) {
        self.name = name
        self.articles = articles
        self.keywords = keywords ?? [name.lowercased()]
    }

    var id: String { name }
    var leadArticle: String { articles[0] }

    static let all: [Animal] = [
        Animal(name: "Gorilla", articles: ["Gorilla", "Mountain gorilla", "Western gorilla"], keywords: ["gorilla", "silverback"]),
        Animal(name: "Lion", articles: ["Lion", "Asiatic lion"], keywords: ["lion", "panthera leo"]),
        Animal(name: "Tiger", articles: ["Tiger", "Bengal tiger", "Siberian tiger"]),
        Animal(name: "Hippo", articles: ["Hippopotamus"]),
        Animal(name: "Rhino", articles: ["Rhinoceros", "White rhinoceros", "Black rhinoceros"]),
        Animal(name: "Elephant", articles: ["Elephant", "African bush elephant", "Asian elephant"]),
        Animal(name: "Giraffe", articles: ["Giraffe"]),
        Animal(name: "Zebra", articles: ["Zebra", "Plains zebra"]),
        Animal(name: "Cheetah", articles: ["Cheetah"]),
        Animal(name: "Panda", articles: ["Giant panda"]),
        Animal(name: "Polar Bear", articles: ["Polar bear"], keywords: ["polar bear", "ursus maritimus"]),
        Animal(name: "Penguin", articles: ["Penguin", "Emperor penguin"], keywords: ["penguin", "aptenodytes", "pygoscelis", "spheniscus"]),
    ]
}

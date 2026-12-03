import Foundation

/// What the Counting game shows a handful of.
nonisolated enum CountingItem: CaseIterable, Hashable, Sendable {
    case star, heart, leaf, fish, moon, drop

    var symbol: String {
        switch self {
        case .star: "star.fill"
        case .heart: "heart.fill"
        case .leaf: "leaf.fill"
        case .fish: "fish.fill"
        case .moon: "moon.fill"
        case .drop: "drop.fill"
        }
    }

    func name(count: Int) -> String {
        let singular = switch self {
        case .star: "star"
        case .heart: "heart"
        case .leaf: "leaf"
        case .fish: "fish"
        case .moon: "moon"
        case .drop: "drop"
        }
        guard count != 1 else { return singular }
        switch self {
        case .leaf: return "leaves"
        case .fish: return "fish"
        default: return singular + "s"
        }
    }
}

/// One round of Counting: some number of one kind of item.
nonisolated struct CountingRound: Equatable {
    static let range = 1...10

    let count: Int
    let item: CountingItem

    var itemName: String { item.name(count: count) }

    /// "five stars"
    var summary: String { "\(Self.word(for: count)) \(itemName)" }

    static func word(for number: Int) -> String {
        let words = ["zero", "one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten"]
        return words.indices.contains(number) ? words[number] : String(number)
    }
}

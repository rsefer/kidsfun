import Foundation

/// One sticker: an emoji (colorful on every Apple platform, so no artwork to ship) and the name VoiceOver reads.
nonisolated struct Sticker: Hashable, Identifiable, Sendable {
    let emoji: String
    let name: String

    var id: String { emoji }
}

/// A group of stickers on the tray ("Animals", "Space", ...).
nonisolated struct StickerCategory: Identifiable, Hashable, Sendable {
    let title: String
    let systemImage: String
    let stickers: [Sticker]

    var id: String { title }
}

/// Every sticker the book offers, grouped into categories. Add a category or sticker here and it appears in the tray.
nonisolated enum StickerCatalog {
    static let categories: [StickerCategory] = [
        StickerCategory(title: "Animals", systemImage: "pawprint.fill", stickers: [
            Sticker(emoji: "🐶", name: "Dog"), Sticker(emoji: "🐱", name: "Cat"), Sticker(emoji: "🐘", name: "Elephant"),
            Sticker(emoji: "🦁", name: "Lion"), Sticker(emoji: "🐯", name: "Tiger"), Sticker(emoji: "🦒", name: "Giraffe"),
            Sticker(emoji: "🐼", name: "Panda"), Sticker(emoji: "🐸", name: "Frog"), Sticker(emoji: "🐵", name: "Monkey"),
            Sticker(emoji: "🐧", name: "Penguin"), Sticker(emoji: "🦓", name: "Zebra"), Sticker(emoji: "🐻", name: "Bear"),
            Sticker(emoji: "🐰", name: "Rabbit"), Sticker(emoji: "🦄", name: "Unicorn"), Sticker(emoji: "🐷", name: "Pig"),
            Sticker(emoji: "🐮", name: "Cow"),
        ]),
        StickerCategory(title: "Ocean", systemImage: "fish.fill", stickers: [
            Sticker(emoji: "🐠", name: "Fish"), Sticker(emoji: "🐬", name: "Dolphin"), Sticker(emoji: "🐳", name: "Whale"),
            Sticker(emoji: "🐙", name: "Octopus"), Sticker(emoji: "🐢", name: "Turtle"), Sticker(emoji: "🦀", name: "Crab"),
            Sticker(emoji: "🦈", name: "Shark"), Sticker(emoji: "🐚", name: "Shell"), Sticker(emoji: "🦑", name: "Squid"),
            Sticker(emoji: "🌊", name: "Wave"),
        ]),
        StickerCategory(title: "Dinosaurs", systemImage: "lizard.fill", stickers: [
            Sticker(emoji: "🦖", name: "T. rex"), Sticker(emoji: "🦕", name: "Long-neck dinosaur"),
            Sticker(emoji: "🥚", name: "Egg"), Sticker(emoji: "🌋", name: "Volcano"), Sticker(emoji: "🌴", name: "Palm tree"),
            Sticker(emoji: "🦴", name: "Bone"),
        ]),
        StickerCategory(title: "Space", systemImage: "moon.stars.fill", stickers: [
            Sticker(emoji: "🚀", name: "Rocket"), Sticker(emoji: "🌙", name: "Moon"), Sticker(emoji: "⭐", name: "Star"),
            Sticker(emoji: "🪐", name: "Ringed planet"), Sticker(emoji: "☀️", name: "Sun"), Sticker(emoji: "🌍", name: "Earth"),
            Sticker(emoji: "👽", name: "Alien"), Sticker(emoji: "👩‍🚀", name: "Astronaut"), Sticker(emoji: "☄️", name: "Comet"),
            Sticker(emoji: "🛸", name: "Flying saucer"),
        ]),
        StickerCategory(title: "Vehicles", systemImage: "car.fill", stickers: [
            Sticker(emoji: "🚗", name: "Car"), Sticker(emoji: "🚌", name: "Bus"), Sticker(emoji: "🚒", name: "Fire truck"),
            Sticker(emoji: "🚜", name: "Tractor"), Sticker(emoji: "✈️", name: "Airplane"), Sticker(emoji: "🚂", name: "Train"),
            Sticker(emoji: "🚁", name: "Helicopter"), Sticker(emoji: "⛵", name: "Sailboat"), Sticker(emoji: "🚑", name: "Ambulance"),
            Sticker(emoji: "🚓", name: "Police car"), Sticker(emoji: "🚲", name: "Bicycle"), Sticker(emoji: "🚚", name: "Delivery truck"),
        ]),
        StickerCategory(title: "Nature", systemImage: "leaf.fill", stickers: [
            Sticker(emoji: "🌸", name: "Blossom"), Sticker(emoji: "🌳", name: "Tree"), Sticker(emoji: "🌈", name: "Rainbow"),
            Sticker(emoji: "🌻", name: "Sunflower"), Sticker(emoji: "☁️", name: "Cloud"), Sticker(emoji: "🍄", name: "Mushroom"),
            Sticker(emoji: "🌵", name: "Cactus"), Sticker(emoji: "🍂", name: "Leaves"), Sticker(emoji: "⛰️", name: "Mountain"),
            Sticker(emoji: "🦋", name: "Butterfly"), Sticker(emoji: "🐝", name: "Bee"), Sticker(emoji: "🐞", name: "Ladybug"),
        ]),
        StickerCategory(title: "Food", systemImage: "carrot.fill", stickers: [
            Sticker(emoji: "🍎", name: "Apple"), Sticker(emoji: "🍌", name: "Banana"), Sticker(emoji: "🍓", name: "Strawberry"),
            Sticker(emoji: "🍕", name: "Pizza"), Sticker(emoji: "🍦", name: "Ice cream"), Sticker(emoji: "🍩", name: "Doughnut"),
            Sticker(emoji: "🍪", name: "Cookie"), Sticker(emoji: "🥕", name: "Carrot"), Sticker(emoji: "🍉", name: "Watermelon"),
            Sticker(emoji: "🧁", name: "Cupcake"), Sticker(emoji: "🍇", name: "Grapes"), Sticker(emoji: "🍊", name: "Orange"),
        ]),
        StickerCategory(title: "Fun", systemImage: "party.popper.fill", stickers: [
            Sticker(emoji: "😀", name: "Happy face"), Sticker(emoji: "😍", name: "Heart eyes"), Sticker(emoji: "🥳", name: "Party face"),
            Sticker(emoji: "😎", name: "Cool face"), Sticker(emoji: "🎈", name: "Balloon"), Sticker(emoji: "🎁", name: "Present"),
            Sticker(emoji: "🎨", name: "Paint palette"), Sticker(emoji: "🎵", name: "Music note"), Sticker(emoji: "❤️", name: "Heart"),
            Sticker(emoji: "🎂", name: "Birthday cake"), Sticker(emoji: "🏆", name: "Trophy"), Sticker(emoji: "🎉", name: "Party popper"),
        ]),
    ]

    /// Looks a sticker up by its emoji, for rebuilding a saved picture.
    static func sticker(withID id: String) -> Sticker? {
        categories.lazy.flatMap(\.stickers).first { $0.id == id }
    }
}

import Foundation

/// Groups pictured subjects by the first letter of their name, across every category. Letters nothing starts with
/// are left out, so the ABCs game only visits letters it can illustrate.
nonisolated struct AlphabetIndex {
    private let byLetter: [Character: [Subject]]

    init(subjects: [Subject]) {
        var groups: [Character: [Subject]] = [:]
        for subject in subjects {
            if let letter = Self.letter(of: subject) {
                groups[letter, default: []].append(subject)
            }
        }
        byLetter = groups
    }

    /// The letters that have at least one subject, in alphabetical order.
    var letters: [Character] { byLetter.keys.sorted() }

    func subjects(for letter: Character) -> [Subject] { byLetter[letter] ?? [] }

    static func letter(of subject: Subject) -> Character? {
        guard let first = subject.spokenName.first(where: \.isLetter) else { return nil }
        return Character(first.uppercased())
    }

    /// How a letter should be read aloud (a bare "A" can be read as the article).
    static func spokenName(of letter: Character) -> String {
        let names = [
            "A": "ay", "B": "bee", "C": "see", "D": "dee", "E": "ee", "F": "eff", "G": "jee", "H": "aitch",
            "I": "eye", "J": "jay", "K": "kay", "L": "ell", "M": "em", "N": "en", "O": "oh", "P": "pee",
            "Q": "cue", "R": "are", "S": "ess", "T": "tee", "U": "you", "V": "vee", "W": "double you",
            "X": "ex", "Y": "why", "Z": "zee",
        ]
        return names[String(letter).uppercased()] ?? String(letter)
    }
}

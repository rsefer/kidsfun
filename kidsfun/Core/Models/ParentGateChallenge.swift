import Foundation

/// A grown-up question (a sum a toddler can't answer) that guards leaving games.
nonisolated struct ParentGateChallenge: Equatable, Sendable {
    let left: Int
    let right: Int
    /// Four possible answers, one of them correct, in display order.
    let choices: [Int]

    var answer: Int { left + right }
    var question: String { "What is \(left) + \(right)?" }

    func isCorrect(_ choice: Int) -> Bool { choice == answer }

    static func random(using generator: inout some RandomNumberGenerator) -> ParentGateChallenge {
        let left = Int.random(in: 6...9, using: &generator)
        let right = Int.random(in: 4...9, using: &generator)
        let answer = left + right
        let wrong = (answer - 4...answer + 4).filter { $0 != answer }.shuffled(using: &generator).prefix(3)
        return ParentGateChallenge(left: left, right: right, choices: ([answer] + wrong).shuffled(using: &generator))
    }

    static func random() -> ParentGateChallenge {
        var generator = SystemRandomNumberGenerator()
        return random(using: &generator)
    }
}

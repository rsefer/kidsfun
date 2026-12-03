import Foundation

/// One round of "Find the …": a target and a few pictures to choose from (the target is always among them).
nonisolated struct FindTheRound: Equatable {
    let target: Subject
    let choices: [Subject]

    /// - Parameter choiceCount: how many pictures to show, including the target (clamped to what's available).
    static func make(target: Subject, from subjects: [Subject], choiceCount: Int, using generator: inout some RandomNumberGenerator) -> FindTheRound {
        let others = subjects.filter { $0 != target }.shuffled(using: &generator)
        let extras = others.prefix(max(choiceCount - 1, 0))
        let choices = ([target] + extras).shuffled(using: &generator)
        return FindTheRound(target: target, choices: choices)
    }

    static func make(target: Subject, from subjects: [Subject], choiceCount: Int) -> FindTheRound {
        var generator = SystemRandomNumberGenerator()
        return make(target: target, from: subjects, choiceCount: choiceCount, using: &generator)
    }
}
